# AzuraCast Live Listener IP Manager (No station restart required)

A Bash utility for managing IPv4/IPv6 entries in an AzuraCast station's `ip_bans.txt` file and requesting disconnection of matching active listeners through the Icecast admin API.

**The script does not use iptables, nftables, fail2ban, or host firewall rules.**

## Features

- Validates IPv4 and IPv6 addresses.
- Adds an IP address to the configured `ip_bans.txt` file.
- Queries active clients on a configured Icecast mount using `listclients`.
- Sends `killclient` requests for clients whose IP matches the selected address.
- Queries the mount again to check whether matching sessions remain.
- Removes an IP address from the ban file.
- Checks whether an IP address is present in the ban file.
- Creates timestamped backups before modifying the ban file.

## Important: understand what is enforced

This utility writes to `ip_bans.txt` and uses the Icecast admin API to disconnect matching active clients. **Whether entries in that file prevent future connections depends on the Icecast/AzuraCast configuration in the specific installation.** Verify that your Icecast configuration actually loads and enforces this file before relying on it as a complete access-control mechanism.

A successful `killclient` request is not, by itself, proof that the IP is permanently blocked. The script performs a follow-up `listclients` query and reports whether matching sessions remain at that moment.

## Requirements

- Linux host with Bash.
- Docker CLI access to the AzuraCast container.
- Python 3 on the host and in the AzuraCast container.
- An Icecast admin endpoint reachable from inside the container.
- Permission to read the station configuration and modify `ip_bans.txt`.
- Icecast admin credentials stored in the station's `icecast.xml`.

## Installation

```bash
git clone https://github.com/janux-xx/azuracast-live-listener-ip-manager.git
cd azuracast-live-listener-ip-manager

cp config.env.example config.env
nano config.env

chmod 750 block_ip.sh
./block_ip.sh
```

Edit `config.env` and set the paths **as seen from inside the AzuraCast container**, the exact Icecast mount, and the container name.

`config.env` is intentionally excluded from Git. Do not publish credentials, private hostnames, internal IP addresses, or production configuration.

## Menu

1. **BLOCK IP** — adds the IP to the ban file, finds matching active clients on the configured mount, requests their disconnection, and checks again.
2. **UNBLOCK IP** — removes the IP from the ban file.
3. **CHECK IP** — checks whether the IP appears in the ban file.
0. **EXIT** — exits without changes.

## Operational notes

- The script does not restart AzuraCast, Icecast, or the station.
- The script only queries the configured mount.
- The script uses the credentials found in `icecast.xml`; it does not print them.
- Backups are created in the same directory as `ip_bans.txt`, with a timestamp suffix.
- If the ban file is updated but the Icecast API request fails, the script reports that active-session disconnection was not verified. Review the output and check the Icecast configuration.
- Run first in a test environment and confirm the behavior for your AzuraCast/Icecast version before production use.

## Security

Treat `config.env`, `icecast.xml`, and the generated backups as sensitive. Restrict filesystem permissions and do not include them in issue reports or screenshots.

## Contributing

Bug reports and pull requests are welcome. Include the AzuraCast/Icecast version and sanitized error output. Never include passwords, tokens, public listener IPs, or private infrastructure details.

## License

MIT. See [LICENSE](LICENSE).
