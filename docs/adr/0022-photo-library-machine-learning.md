# 22. Machine learning for the photo library on the GPU

Date: 2026-12-27

Status: Accepted

## Context

Immich can search photos by content and group faces with a separate machine learning service. It was off since the migration ([ADR 13](0013-photo-library-migration.md)), and [ADR 21](0021-fedora-virtual-machines.md) moved the library to virtual machine 2025 without the GPU. The library has 27,896 assets.

This serves the first purpose, running the homelab.

## Options considered

### Where it runs

- **On the integrated GPU of `pve01`**, in the virtual machine of the photo library. Strongest argument: hardware acceleration, with the service next to the library. Chosen.
- **On the CPU of `pve01`.** Strongest argument: no virtual function and no GPU driver, and 32-bit precision. Rejected: a Pentium Gold 8505 is not powerful enough.
- **On the CPU of another machine.** Strongest argument: a faster CPU, and no load on `pve01`. Rejected: no GPU acceleration, and search would depend on two hosts. It is the fallback if the GPU proves unreliable.

### How the virtual machine gets the GPU

- **An SR-IOV virtual function with the `xe` driver of the kernel.** Strongest argument: the host keeps the GPU, other virtual machines can get a function later, and no external module is needed. Chosen.
- **The module [`i915-sriov-dkms`](https://github.com/strongtz/i915-sriov-dkms).** Strongest argument: another user runs it on the same processor. Rejected: it calls itself highly experimental, and a kernel update [can break its build](https://github.com/strongtz/i915-sriov-dkms/issues/517).
- **Passthrough of the whole GPU.** Strongest argument: the simplest setup in a virtual machine. Rejected: no other guest could use the GPU.

### Search model

Recall and time are the [measurements of Immich](https://docs.immich.app/features/searching) for Italian, on another processor.

- **`ViT-B-16-SigLIP2__webli`**: 83.32%, 5.81 ms. Strongest argument: it understands Italian and English whatever the language of the user. Chosen. It is also the default of Immich v4.0.1.
- **`ViT-B-32__openai`**, the previous model: 23.39%, 2.26 ms. Strongest argument: the least memory. Rejected: searches in Italian gave wrong results.
- **`ViT-L-16-SigLIP2-256__webli`**: 85.70%, 23.77 ms. Strongest argument: better recall, and the library is indexed only once. Rejected: 2.4 points for four times the work.

### Immich settings

- **A configuration file with only the settings that differ from the defaults.** Strongest argument: the settings are reviewed in this repository, in one readable place. Chosen.
- **`IMMICH_CONFIG_*` variables.** Strongest argument: no file to mount. Rejected: harder to read as they grow.
- **The web UI.** Strongest argument: nothing to maintain, and the database backup already holds the settings. Rejected: changes leave no trace in the repository.

## Decision

- Virtual machine 2025 gets one virtual function through the resource mapping `gpu`, 4 cores and 8 GB of memory. The setup of the host is in a [note](../notes/gpu-virtual-functions.md).
- The service runs the OpenVINO image of Immich, pinned by tag and digest, on the network `proxy`: it needs the Internet to download the models.
- It handles one request at a time (`MACHINE_LEARNING_REQUEST_THREADS=1`), because concurrent requests gave wrong faces ([note](../notes/immich-machine-learning.md)).
- `ansible/templates/photos/immich.yml` holds the settings. Text recognition stays off.

## Consequences

- Tested on 2026-12-27: with face detection at one photo at a time, the GPU found 35,274 faces in 7,994 photos, against 35,218 in 7,978 before the move to the GPU, without errors.
- The search index was built with two requests at a time, before the limit. No error was logged, but if results look wrong, run Smart Search again on all photos.
- The settings in the file are locked in the web UI, and an invalid value stops Immich from starting.
- Defaults that differ from the values saved in the database must stay in the file, or the old values apply.
- The virtual machine does not start when the virtual function is missing.
- Changing the search model means indexing every photo again.
- Backing out: point `machineLearning.urls` to a service on another machine, or set `machineLearning.enabled` to `false`; then remove `gpu_mapping` from the virtual machine and the role `gpu`. Photos and albums do not depend on machine learning.
