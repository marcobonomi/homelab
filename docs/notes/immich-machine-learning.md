# Immich machine learning on an Intel GPU

Lessons from [ADR 22](../adr/0022-photo-library-machine-learning.md), with Immich v4.0.1, its OpenVINO image and a virtual function of an Alder Lake GPU.

## Concurrent requests give wrong results without an error

On 2026-12-27 face detection ran on the whole library, first with 8 photos at a time, then with 1:

| | Before, without this GPU | 8 at a time | 1 at a time |
|---|---|---|---|
| Faces | 35,218 | 49,706 | 35,274 |
| Photos with faces | 7,978 | 4,849 | 7,994 |
| Most faces in one photo | 56 | 4,831 | 56 |

- **Most of the wrong results came with no error.** After 30 minutes the driver also ran out of memory (`xe … VM worker error: -12`) and about 5,370 photos failed. At 04:05 the kernel killed the service. What filled the memory was not established.
- **The likely cause is concurrency**, the only setting of face detection that changed between the two runs. [immich#34562](https://github.com/immich-app/immich/issues/34562) reports the same for text recognition on an Arc A380. More than one at a time was not tested again.
- **The limit belongs in the machine learning service.** The concurrency of a job limits that job only, and new photos start search and face detection together. `MACHINE_LEARNING_REQUEST_THREADS=1` makes every request wait for the one before.

To check the result, compare these numbers with a database dump from before the change:

```sql
with x as (select "assetId", count(*) n from asset_face group by 1)
select sum(n) faces, count(*) photos, max(n) most from x;
```

## Do not start jobs while a model downloads

The service [checks only `model.onnx`](https://github.com/immich-app/immich/blob/v4.0.1/machine-learning/immich_ml/models/base.py), which arrives before the larger `model.safetensors`. A request in between fails to load the model, and after two attempts the service answers every request with an error 500 until it restarts.

1. Search once in Immich: this downloads the whole model.
2. Wait for `Loading textual model` in `journalctl -fu immich-machine-learning`. It is written after the download.
3. Start the job.

If jobs already fail, restart `immich-machine-learning`.

## Starting a job on all photos deletes the previous results

- **Smart Search** empties the index first, so search finds nothing until the job proceeds.
- **Face detection** deletes every face and person found by machine learning, [with their names](https://github.com/immich-app/immich/blob/v4.0.1/server/src/services/person.service.ts). The three names given here were lost; an older database dump still holds them.
- *Missing* skips a photo that was processed before, even if a later run deleted its faces and then failed.
