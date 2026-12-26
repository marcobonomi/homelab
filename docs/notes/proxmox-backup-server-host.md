# Proxmox Backup Server host

Proxmox Backup Server runs on a separate device at `10.40.0.30`, on the management VLAN, and is not managed by this repository yet. Settings changed by hand on 2026-12-12:

```sh
proxmox-backup-manager dns set --dns1 10.40.0.254 --search mgmt.internal.marcobonomi.com
systemctl restart chrony
postconf -e 'myhostname = pbs.mgmt.internal.marcobonomi.com' 'relayhost = [10.20.0.15]:25'
postfix reload
```

- **The DNS settings of an earlier network were left behind.** `/etc/resolv.conf` pointed at `10.0.0.1` with `search local`, which did not resolve names. The management VLAN uses its gateway, as `pve01` does.
- **Without DNS, chrony never synchronized, and nothing reported it.** `chronyc sources` was empty, `chronyc activity` showed `8 sources with unknown address`, and the clock was about 104 seconds ahead. After the DNS fix and a restart, `makestep 1 3` in `/etc/chrony/chrony.conf` corrected the offset at once.
- **`timedatectl` shows the problem at a glance:** `System clock synchronized: no`.
- **Updates had stopped too.** After the DNS fix, `apt update` found 88 packages to upgrade, many from `trixie-security`. They were installed with `apt full-upgrade`, which the Proxmox wiki recommends over `apt upgrade` ([System Software Updates](https://pve.proxmox.com/wiki/System_Software_Updates)), followed by a reboot for the new kernel.
- **Retention runs on Proxmox Backup Server, not on `pve01`.** `prune-backups keep-all=1` on the backup job only means that `pve01` deletes nothing, and the backup token could not prune anyway. The datastore `nvme` has a prune job at 2:00 (`keep-daily 7`, `keep-weekly 5`, `keep-monthly 6`, `keep-yearly 1`), a verify job at 3:00 that skips snapshots verified in the last 30 days, and garbage collection on Saturdays at 7:00. Reviewed and kept on 2026-12-12; check with `proxmox-backup-manager prune-job list`, `verify-job list` and `garbage-collection status nvme`.
- **Mail goes through the relay** as decided in [ADR 19](../adr/0019-host-mail-through-the-relay.md).
- **Backups are written by a dedicated token**, as described in [the token note](pbs-backup-token.md).

## Review on 2026-12-13

Changed by hand, from the shell of the web interface:

```sh
apt purge corosync-qnetd
printf 'PasswordAuthentication no\nPermitRootLogin prohibit-password\n' > /etc/ssh/sshd_config.d/10-key-only.conf
sshd -t && systemctl reload ssh
proxmox-backup-manager acl update / Audit --auth-id pulse-monitor@pbs --delete true
sed -i.bak '/ root@pve$/d' /root/.ssh/authorized_keys
systemctl disable --now rpcbind.socket rpcbind.service
```

- **Leftovers of earlier setups were still active.** `corosync-qnetd` was the quorum device of a cluster that `pve01` left when it was reinstalled (`pvecm status` reports no `corosync.conf`); an ACL pointed at the removed user `pulse-monitor@pbs`; an SSH key belonged to a host named `pve`; `rpcbind` listened on port 111 for NFS, which is not used. Port 111 was still closed after the reboot of 2026-12-19.
- **Access goes through the shell of the web interface.** `root@pam` has TOTP and recovery keys, kept in the password manager. If the second factor is lost, remove it from the physical console with `proxmox-backup-manager user tfa delete root@pam <id>`. SSH accepts keys only.
- **`sync-job list` shows only pull jobs by default.** Push jobs need `--sync-direction all` or `push` ([CLI reference](https://pbs.proxmox.com/docs/proxmox-backup-manager/synopsis.html)).
- **A copy outside the home goes to a Proxmox Backup Server hosted by Tuxis**, through the remote `tuxis` and a push sync job: daily at 5:00, every group, only encrypted and verified snapshots, without removing vanished ones. The remote datastore has a quota, a prune job (`keep-daily 7`, `keep-weekly 4`, `keep-monthly 3`), a daily garbage collection with a one-hour access-time cutoff, and a weekly verify job; its notifications go to the account's email address.
- **The copy had silently stopped.** The sync failed every day from 2026-11-14 with `client error (Connect)`, probably because of the broken DNS, and mail did not leave the host; after the DNS fix it failed with `Disk quota exceeded`, because stale groups filled the quota. Before the cleanup, the remote held only two groups of old guests, last copied on 2026-10-03. Failed tasks are listed with `proxmox-backup-manager task list --all --limit 1000 | grep -v '│ OK '`.
- **The datastore shares the root file system.** `/mnt/datastore` is a folder on `/` (ext4 on LVM, one NVMe disk): a full datastore fills the system disk, and reinstalling the system without keeping that volume deletes every backup.
