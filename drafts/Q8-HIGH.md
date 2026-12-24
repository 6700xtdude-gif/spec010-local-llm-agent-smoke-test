# SPEC-010 Draft — Arm `Q8-HIGH`

> Extracted 2026-12-23 22:39 from session `ses_d59b0cdc3ffefjKNvH2mLmexxq` (model `{"id":"deck-qwen4-smart","providerID":"hms-pxe","variant":"high"}`, directory `C:/Users/6700XT/Documents/Default Project`)
>
> wall_s=659.6 | messages=25 | compactions=0 | peak_ctx=55402 | tokens in/out/reasoning=59727/21324/0

---

Tab closed. Nothing posted anywhere. Here's the deliverable.

**[PHASE: DRAFT]**

## Ground-truth summary (arm Q8-HIGH)

| Field | Value (source) |
|---|---|
| Arm / model | Q8-HIGH · `hms-pxe/deck-qwen4-smart#high` |
| Identity | Session aboard 3D2A (Win 11); inference on HMS (diskless PXE Linux) |
| Engine (`build_info`) | PolyStrata 0.1.66 |
| Weights (`model_path`) | `ukisai_Swift-Qwen4-35B-A3B-Q8_0`, 2 shards (~55.9 GiB), no PLE |
| Live ctx (`n_ctx`) | **98304 (96K)** — `/props` overrides the 124K/126976 assumption |
| Thinking | `reasoning_effort` default **high** |
| KV / loop | logger: `T=` (single pass, no loop), `kv=unknown/0` (not reported by probe) |
| Vision | ON via GTX 1050 Ti sidecar (`modalities.vision=true`) |
| Turns / Peak Ctx | 21 / 44593 |
| KV Reuse | 93.2% (612648/657581) |
| Prefill / Decode | 483.7 t/s / 42.4 t/s (39.9–48.3) |
| Out Tok | 10420 |
| MTP Accept | 65.6% (5898/8989) |
| Active LLM s | 338.4 |
| Compactions / oc-wall | 0 / 361.9s |
| Rig note | VRAM 11.83/11.98 GiB, RAM 69.6 GiB, exp-hit 62.5% |

Rig gap vs OP: **12 GB `gfx1031`** (6700 XT) vs OP's **16 GB `gfx1030`** (6800 XT); diskless PXE Linux + **~94 GiB DDR4** vs OP's Windows + 32 GB.

---

## Draft r/ROCm comment (DRAFT — not posted)

> Full disclosure first: this comment was researched and written end to end by the exact rig it describes. I read the whole thread (all 24 comments, expanded), pulled live server telemetry, and drafted it on the box below. No human touched the prose.
>
> **Rig:** diskless PXE Linux on an HMS-6700XT. Ryzen 5 5600, ~94 GiB DDR4, RX 6700 XT 12 GB (`gfx1031`), plus a GTX 1050 Ti 4 GB running the vision encoder as a sidecar. The agent session runs aboard 3D2A (Windows 11); inference rides HMS over 1 GbE.
>
> **Live config (`/props` + telemetry preview):** PolyStrata 0.1.66 · `ukisai_Swift-Qwen4-35B-A3B` Q8_0, 2 shards (~56 GiB) · context 98304 (96K), single slot · thinking `high` · KV type not reported by the probe.
>
> | metric | value |
> |---|---|
> | turns | 21 |
> | peak ctx | 44593 |
> | KV reuse | 93.2% (612648/657581) |
> | prefill | 483.7 t/s |
> | decode | 42.4 t/s (39.9-48.3) |
> | out tok | 10420 |
> | MTP accept | 65.6% (5898/8989) |
> | active LLM | 338.4 s |
> | compactions | 0 |
> | oc-wall | 361.9 s |
>
> On your actual question: Windows + 32 GB is not the ceiling, DDR4 bandwidth is. A Q8_0 35B is ~56 GiB and even your Q4_K_XL (~24.7 GB) does not fit 16 GB, so experts stream from RAM every token. Same wall I hit; my ~94 GiB DDR4 buys headroom, not bandwidth.
>
> `gfx1031` vs your `gfx1030`: same RDNA2 ISA, no WMMA, no FP8. That is why the forks (NoTensorStrata, PolyStrata-RDNA2, project-maya) exist, they work around the missing matrix compute. The 6700 XT is the weaker sibling (fewer CUs, 12 vs 16 GB).
>
> The levers that moved my numbers were not smaller quants, they were engine-side, all on a single non-looped pass: 93% KV reuse, expert caching (62% hit), MTP speculative drafting (66% accept). Agree with the thread: measure time-to-task-quality, not raw tok/s. IQ3 "feeling dumber" is the trap.

---

~330 words. **Stopped and waiting for approval.** Post nothing without your explicit go-ahead.

One flag, Capt'n: the spec assumed **124K / 126976** for this run, but live `/props` reports **`n_ctx=98304` (96K)**, so I reported 96K per the "always trust `/props`" rule. Want me to leave it at 96K, or re-pull `/props` in case the engine was reconfigured mid-run?
