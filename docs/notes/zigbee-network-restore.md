# Restoring the Zigbee network of Zigbee2MQTT

On 2026-12-28 Zigbee2MQTT 2.14.4 moved to another virtual machine with its Zigbee adapter, a Z-Stack 3 stick ([ADR 24](../adr/0024-home-assistant-os.md)). Its first start failed after 100 seconds:

```text
network commissioning timed out - most likely network with the same panId or extendedPanId already exists nearby
```

## Cause

- **Zigbee2MQTT was creating a new network.** It does so when the network on the adapter does not match `configuration.yaml` and `coordinator_backup.json` does not match it either ([source](https://github.com/Koenkk/zigbee-herdsman/blob/v11.3.0/src/adapter/z-stack/adapter/manager.ts)). It clears the adapter first, so from then on the network exists only in the backup file.
- **The backup did not match because of one field.** `channel` was 25, as in the configuration, but `channel_mask` was still 11, probably since an earlier change of channel. Only `channel_mask` [is compared, and used as the channel of the restored network](https://github.com/Koenkk/zigbee-herdsman/blob/v11.3.0/src/adapter/z-stack/adapter/adapter-backup.ts).
- **Not explained:** why the network on the adapter was not recognised in the first place.

## Before moving the adapter

In `coordinator_backup.json`, check that `channel_mask` holds the same channel as `channel` and as `configuration.yaml`. The PAN ID is decimal in the configuration and hexadecimal in the backup.

## Recovery

1. Stop Zigbee2MQTT and do not start it again: a new network that forms correctly overwrites `coordinator_backup.json`, and every device must be paired again.
2. Copy its directory elsewhere. On Home Assistant OS it is `/mnt/data/supervisor/homeassistant/zigbee2mqtt`.
3. In `coordinator_backup.json`, set `channel_mask` to the right channel and add 100000 to `frame_counter`. Devices ignore messages with a counter lower than the last one they saw (from memory), and a restore adds only 2500 to a file that can be a day old.
4. Start Zigbee2MQTT. The log must say `zigbee-herdsman started (restored)`. `(reset)` means a new network: stop it at once.

After the restore the 10 devices were still known and answered, without pairing.

## Commands inside Home Assistant OS

From `pve01`, without typing in the console:

```sh
qm guest exec 2020 -- sh -c 'ls -l /mnt/data/supervisor/homeassistant'
```

The system has few tools: `diff`, for example, is missing.
