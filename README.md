# azuracast-live-listener-ip-manager
Bash utility to manage listener IP bans and disconnect active Icecast clients through the admin API in AzuraCast.


# Live Listener IP Blocking & Disconnection via Icecast API

Hello AzuraCast Community!

I'd like to share a custom Bash script developed for managing listener IP addresses on AzuraCast, using the Icecast administrative API.

The main goal is to **block unwanted listener IPs and immediately disconnect their active sessions without restarting the station or interrupting the live broadcast.**

### Key Features

- **IPv4 and IPv6 support:** Validates IP addresses before processing.
- **Live IP blocking:** Adds the selected IP to AzuraCast's `ip_bans.txt` file.
- **Immediate disconnection:** Uses the Icecast API (`listclients` and `killclient`) to identify and disconnect all active listeners matching the IP.
- **Automatic verification:** Checks whether any connections from the target IP remain active.
- **Unblock functionality:** Removes an IP from the blacklist.
- **IP status check:** Allows administrators to check whether an IP is currently blocked.
- **Automatic backups:** Creates a timestamped backup of the blacklist before modifying it.

### How It Works

The script communicates with the AzuraCast Docker container and interacts directly with the Icecast administrative API.

When an IP is blocked:
1. The IP is added to `ip_bans.txt`.
2. The script queries Icecast for active listeners on the station's mount point.
3. Matching connections are immediately disconnected using `killclient`.
4. The script verifies that the connections have been terminated.

### Main Advantage

**No station restart required. No broadcast interruption.**

The station continues streaming while listener access is managed in real time.

### Environment

- AzuraCast running in Docker.
- Bash and Python 3.
- Icecast administrative API.
- IPv4 / IPv6 support.

**_Replace: YOUR-STATION-NAME with your station name_**

I'm sharing this script with the community in case it can be useful to other AzuraCast administrators.

Feedback, suggestions, and improvements are welcome!

Best regards!
Janux
