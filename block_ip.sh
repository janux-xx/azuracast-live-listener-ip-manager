#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${CONFIG_FILE:-${SCRIPT_DIR}/config.env}"

if [[ -f "$CONFIG_FILE" ]]; then
    # config.env is a trusted local shell file. Do not use an untrusted file here.
    # shellcheck disable=SC1090
    source "$CONFIG_FILE"
fi

CONTAINER="${AZURACAST_CONTAINER:-azuracast}"
BAN_FILE="${IP_BANS_FILE:-}"
ICECAST_CONFIG="${ICECAST_CONFIG_FILE:-}"
ICECAST_MOUNT="${ICECAST_MOUNT:-}"
ICECAST_ADMIN_URL="${ICECAST_ADMIN_URL:-http://127.0.0.1:8110/admin}"

if [[ -z "$BAN_FILE" || -z "$ICECAST_CONFIG" || -z "$ICECAST_MOUNT" ]]; then
    echo "ERROR: Configure IP_BANS_FILE, ICECAST_CONFIG_FILE and ICECAST_MOUNT in config.env."
    echo "See config.env.example."
    exit 1
fi

if ! command -v docker >/dev/null 2>&1; then
    echo "ERROR: docker command not found."
    exit 1
fi

if ! command -v python3 >/dev/null 2>&1; then
    echo "ERROR: python3 command not found."
    exit 1
fi

if ! docker inspect "$CONTAINER" >/dev/null 2>&1; then
    echo "ERROR: AzuraCast container '$CONTAINER' is not available."
    exit 1
fi


clear 2>/dev/null || true
echo "============================================"
echo "     AZURACAST - LISTENER IP MANAGER"
echo "============================================"
echo
echo "1) LIST BANNED IP ADDRESSES (using less)"
echo "2) CONTINUE TO IP MANAGEMENT"
echo "0) EXIT"
echo

read -r -p "Choose an option: " INITIAL_OPTION

case "$INITIAL_OPTION" in
    1)
        echo
        echo "============================================"
        echo "          CURRENT BAN FILE"
        echo "============================================"
        echo

        docker exec "$CONTAINER" cat "$BAN_FILE" | less

        echo
        echo "Finished."
        exit 0
        ;;

    2)
        echo
        echo "Continuing to IP management..."
        echo
        ;;

    0)
        echo "Operation cancelled."
        exit 0
        ;;

    *)
        echo "Invalid option."
        exit 1
        ;;
esac

read -r -p "Enter an IPv4 or IPv6 address: " IP


if ! IP="$(python3 -c 'import ipaddress,sys; print(ipaddress.ip_address(sys.argv[1].strip()))' "$IP" 2>/dev/null)"; then
    echo "ERROR: Invalid IP address."
    exit 1
fi

echo
echo "IP: $IP"
echo
echo "1) BLOCK IP and disconnect active listeners"
echo "2) UNBLOCK IP"
echo "3) CHECK IP"
echo "0) EXIT"
echo

read -r -p "Choose an option: " OPTION

case "$OPTION" in
    1)
        docker exec -i "$CONTAINER" python3 - \
            "$BAN_FILE" "$IP" "$ICECAST_CONFIG" "$ICECAST_MOUNT" "$ICECAST_ADMIN_URL" <<'PY'
import base64
import datetime
import ipaddress
import os
import shutil
import sys
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET

ban_file, target_text, config_file, mount, base_url = sys.argv[1:]
target = ipaddress.ip_address(target_text)

if not os.path.isfile(ban_file):
    print(f"ERROR: Ban file does not exist: {ban_file}")
    sys.exit(1)

with open(ban_file, "r", encoding="utf-8") as handle:
    lines = handle.read().splitlines()

normalized_lines = []
for line in lines:
    try:
        normalized_lines.append(str(ipaddress.ip_address(line.strip())))
    except ValueError:
        normalized_lines.append(line.strip())

if str(target) not in normalized_lines:
    backup = ban_file + ".bak." + datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
    shutil.copy2(ban_file, backup)
    with open(ban_file, "a", encoding="utf-8") as handle:
        if os.path.getsize(ban_file) > 0 and not open(ban_file, "rb").read().endswith(b"\n"):
            handle.write("\n")
        handle.write(str(target) + "\n")
    print("IP ADDED TO THE BAN LIST.")
    print("Backup created:", backup)
else:
    print("IP was already present in the ban list.")

try:
    config = ET.parse(config_file).getroot()
    username = config.findtext(".//admin-user")
    password = config.findtext(".//admin-password")
    if not username or not password:
        raise ValueError("Icecast admin credentials are missing.")

    token = base64.b64encode(f"{username}:{password}".encode()).decode()
except Exception as exc:
    print("ERROR reading Icecast credentials:", exc)
    print("The IP remains in the ban file; active-session disconnection was not verified.")
    sys.exit(2)

def api_request(endpoint, params):
    query = urllib.parse.urlencode(params)
    request = urllib.request.Request(
        base_url.rstrip("/") + "/" + endpoint + "?" + query,
        headers={"Authorization": "Basic " + token},
    )
    with urllib.request.urlopen(request, timeout=10) as response:
        return response.read()

def matching_clients():
    root = ET.fromstring(api_request("listclients", {"mount": mount}))
    found = []
    for listener in root.findall(".//listener"):
        client_id = listener.findtext("ID") or listener.get("id")
        client_ip = listener.findtext("IP")
        if not client_id or not client_ip:
            continue
        try:
            if ipaddress.ip_address(client_ip.strip()) == target:
                found.append(client_id)
        except ValueError:
            continue
    return found

try:
    clients = matching_clients()
    print("Matching active connections:", len(clients))
    for client_id in clients:
        api_request("killclient", {"mount": mount, "id": client_id})
        print("Disconnect request sent for client ID:", client_id)

    remaining = matching_clients()
    if remaining:
        print("WARNING: Matching connections remain:", ", ".join(remaining))
        sys.exit(3)
    if clients:
        print("VERIFICATION OK: No matching active connections remain.")
    else:
        print("No active connection from this IP was found.")
except Exception as exc:
    print("ERROR during live disconnection:", exc)
    print("The IP remains in the ban file; active-session disconnection was not verified.")
    sys.exit(2)
PY
        ;;
    2)
        docker exec -i "$CONTAINER" python3 - "$BAN_FILE" "$IP" <<'PY'
import datetime
import ipaddress
import os
import shutil
import sys

path, target_text = sys.argv[1:]
target = str(ipaddress.ip_address(target_text))

if not os.path.isfile(path):
    print("ERROR: Ban file does not exist:", path)
    sys.exit(1)

with open(path, "r", encoding="utf-8") as handle:
    lines = handle.read().splitlines()

def same_ip(line):
    try:
        return str(ipaddress.ip_address(line.strip())) == target
    except ValueError:
        return False

remaining = [line for line in lines if not same_ip(line)]
if len(remaining) == len(lines):
    print("IP is not present in the ban list.")
    sys.exit(0)

backup = path + ".bak." + datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
shutil.copy2(path, backup)
with open(path, "w", encoding="utf-8") as handle:
    if remaining:
        handle.write("\n".join(remaining) + "\n")

print("IP REMOVED FROM THE BAN LIST.")
print("Backup created:", backup)
PY
        ;;
    3)
        docker exec -i "$CONTAINER" python3 - "$BAN_FILE" "$IP" <<'PY'
import ipaddress
import os
import sys

path, target_text = sys.argv[1:]
target = str(ipaddress.ip_address(target_text))

if not os.path.isfile(path):
    print("ERROR: Ban file does not exist:", path)
    sys.exit(1)

with open(path, "r", encoding="utf-8") as handle:
    lines = handle.read().splitlines()

blocked = False
for line in lines:
    try:
        if str(ipaddress.ip_address(line.strip())) == target:
            blocked = True
            break
    except ValueError:
        continue

print("RESULT: IP IS IN THE BAN FILE" if blocked else "RESULT: IP IS NOT IN THE BAN FILE")
PY
        ;;
    0)
        echo "Operation cancelled."
        exit 0
        ;;
    *)
        echo "Invalid option."
        exit 1
        ;;
esac

echo
echo "============================================"
echo "          CURRENT BAN FILE"
echo "============================================"
docker exec "$CONTAINER" cat "$BAN_FILE"
echo
echo "Finished."
