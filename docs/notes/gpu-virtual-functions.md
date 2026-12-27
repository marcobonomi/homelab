# GPU virtual functions on pve01

The integrated GPU of `pve01` (Alder Lake, `8086:46b3`) gives one SR-IOV virtual function, `0000:00:02.1`, to the virtual machine of the photo library ([ADR 22](../adr/0022-photo-library-machine-learning.md)). The host keeps the GPU itself. The configuration is set by hand on the node until Ansible manages the virtualization host.

## Kernel parameters

At the end of the line in `/etc/kernel/cmdline`, then `proxmox-boot-tool refresh` and a reboot:

```text
module_blacklist=i915 xe.force_probe=46b3 xe.max_vfs=2
```

To go back, remove them, run `proxmox-boot-tool refresh` and reboot. If the host does not start, remove them from the boot menu with `e`.

## Creating the function at boot

`/etc/udev/rules.d/80-gpu-vf.rules`:

```text
# When xe has the GPU, create one virtual function without a host driver.
ACTION=="add|bind", SUBSYSTEM=="pci", KERNEL=="0000:00:02.0", DRIVER=="xe", ATTR{sriov_drivers_autoprobe}="0"
ACTION=="add|bind", SUBSYSTEM=="pci", KERNEL=="0000:00:02.0", DRIVER=="xe", ATTR{sriov_numvfs}="1"
# Only vfio-pci may take it.
ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0000:00:02.1", ATTR{driver_override}="vfio-pci"
```

- **Without `driver_override`, a virtual machine does not start.** With `sriov_drivers_autoprobe` at `0`, the kernel refuses every driver, `vfio-pci` included, unless the device names it.

## Privileges of the OpenTofu token

OpenTofu creates the resource mapping `gpu` and attaches it to a virtual machine:

```sh
pveum role add TofuMappings --privs "Mapping.Modify,Mapping.Use"
pveum acl modify /mapping/pci --roles TofuMappings,PVEAuditor --users tofu@pve --tokens 'tofu@pve!homelab'
```

With them the token can attach any PCI device of `pve01` to its virtual machines.

## Limits

- A virtual machine with a virtual function does not start when the function is missing or its IOMMU group changed: check with `lspci -nnk | grep -A3 '^00:02\.'`.
- `xe.max_vfs=2` allows a second function for another virtual machine. The number changes only while no virtual machine uses one: set `sriov_numvfs` to `0`, then to the new value. The chip has one video engine, which they would share.
- Tested on 2026-12-25 with two functions: video transcoding in two virtual machines at the same time, while one of them restarted 20 times.
