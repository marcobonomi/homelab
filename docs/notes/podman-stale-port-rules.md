# Podman stale port rules

On 2026-12-05 the first run of `ansible/photos.yml` restarted Traefik twice in a row. Afterwards ports 80 and 443 of container 2030 timed out from every client, although `ss` showed them listening.

- **The forwarding rules of the first Traefik were still there.** Netavark, Podman's network stack, forwards published ports with nftables DNAT rules. `nft list ruleset | grep dnat` showed two sets for ports 80 and 443: one to `10.89.1.8`, the address of the Traefik container that no longer existed, and one to `10.89.1.9`, the running one (`podman inspect traefik`). The first matching rule wins, so packets went to an address with no container, and `openssl s_client` from inside the guest failed with `No route to host`.
- **A listening socket does not prove the port works.** `conmon` holds ports 80 and 443 open, but the DNAT rules decide where packets go.
- **A guest reboot clears the rules.** The rules live in the guest's network namespace, so `pct reboot 2030` removed them and Podman recreated only those of running containers.
- **The probable cause was a handler that restarted Traefik twice**; it was not reproduced. The playbook now has one handler that restarts each changed service once. The same double restart probably also failed the first certificate request: Cloudflare refused the challenge record because an identical one already existed.
