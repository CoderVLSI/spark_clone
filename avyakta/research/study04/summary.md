# Paired pilot results

Each difference is treatment minus control. Negative values favor the treatment for all three primary endpoints. Intervals resample whole seed blocks 10,000 times. They are descriptive and pointwise. See PROTOCOL.md for the locked analysis.

## Development

Seeds observed • 41000, 41001


| Contrast | Primary outcome | Pairs | Mean difference | 95% interval |
|---|---|---:|---:|---:|
| C − B | agency_brier | 2 | -0.2214 | [-0.22503, -0.21777] |
| R − S | meal_time | 2 | +1.16 | [+0.35, +1.97] |

## Held out

Seeds observed • 51000, 51001, 51002, 51003, 51004, 51005


| Contrast | Primary outcome | Pairs | Mean difference | 95% interval |
|---|---|---:|---:|---:|
| C − B | agency_brier | 6 | -0.21929 | [-0.22152, -0.21712] |
| C − D | post_hunger | 6 | +0.00016251 | [-0.0038005, +0.0032498] |
| R − S | meal_time | 6 | -0.01955 | [-0.83839, +0.71001] |

A = scripted, B = no self-model, C = full, D = no episodic memory, F = frozen, U = full without intervention. R = accurate, S = shuffled, N = no recall.

A dash means an estimate or interval was unavailable. Missing data are excluded pairwise. The development seeds are separate from the six planned held-out seeds. Tiny panels can produce unstable or collapsed intervals. These outcomes describe simulation behavior only.
