# SR-IOV virtual function of the integrated GPU, created at boot by a udev rule on the host
# (docs/notes/gpu-virtual-functions.md).
resource "proxmox_hardware_mapping_pci" "gpu" {
  name    = "gpu"
  comment = "GPU virtual functions, managed by OpenTofu."

  # Proxmox VE checks every value against the device when a virtual machine starts.
  map = [
    {
      node         = local.node
      path         = "0000:00:02.1"
      id           = "8086:46b3"
      subsystem_id = "0000:0000"
      iommu_group  = 19
    },
  ]
}
