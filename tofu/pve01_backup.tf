# Nightly backup of every guest to Proxmox Backup Server. Retention, verification
# and garbage collection run on the server (docs/notes/proxmox-backup-server-host.md).
resource "proxmox_backup_job" "nightly" {
  id                = "backup-e52f7463-3718"
  schedule          = "0:30"
  storage           = proxmox_storage_pbs.pbs.id
  all               = true
  enabled           = true
  mode              = "snapshot"
  notes_template    = "{{node}} | {{guestname}} | {{vmid}}"
  notification_mode = "notification-system"

  fleecing = {
    enabled = false
  }

  # Pruning needs a privilege the backup token does not have (docs/notes/pbs-backup-token.md).
  prune_backups = {
    keep-all = "1"
  }
}

resource "proxmox_storage_pbs" "pbs" {
  id          = "pbs"
  server      = "10.40.0.30"
  datastore   = "nvme"
  username    = "pve01@pbs!backup"
  password    = var.pbs_token_secret
  fingerprint = "68:67:88:2e:37:71:fb:62:b6:7c:14:1f:46:29:71:5d:7e:c1:39:39:2a:0e:45:ed:65:32:44:5f:b0:3d:05:0c"
  content     = ["backup"]

  # Proxmox VE returns neither value, and changing one replaces the storage.
  # Removing it deletes the key file on pve01; creating it writes the key back.
  encryption_key = var.pbs_encryption_key
}
