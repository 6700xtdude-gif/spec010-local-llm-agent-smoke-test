# SPEC-010 Draft — Arm `Q8-XHIGH`

> Extracted 2026-12-23 22:47 from session `ses_d59a6b344ffe7rCahIljFyOL10` (model `{"id":"deck-qwen4-smart","providerID":"hms-pxe","variant":"xhigh"}`, directory `C:/Users/6700XT/Documents/Default Project`)
>
> wall_s=449.8 | messages=14 | compactions=0 | peak_ctx=50536 | tokens in/out/reasoning=50734/16002/0

---

[PHASE: DRAFT] SPEC-010 complete through STEP 5. Tabs closed, nothing posted. Here is the full deliverable.

## STEP 2 — COMPILE

**OP's ask:** Runs Qwen4-35B-A3B (UD-Q4_K_XL) on a single 6800 XT (16 GB VRAM) + 32 GB RAM, Windows + ROCm, own llama.cpp build, ~43 t/s on an agent loop at 64k ctx. Has seen much higher numbers on 6800/6900 XT with Strata + Linux, usually with 60–128 GB RAM. Wants card/RAM/OS, engine, and long-context t/s to decide if Windows + 32 GB is the ceiling or he's missing something. (24 comments, all expanded, no collapsed "load more", default Best sort.)

**Themes:**
- **Engines/forks:** radiance (+ opengfx1030 fork; hix2 runs with no ROCm/Vulkan), RDNA2-AgenticMemory.cpp fork, NoTensorStrata / PolyStrata-RDNA2 / project-maya (matrix-compute workarounds for gfx103x), jstamagal/Strata-gfx1030, patched Strata 0.1.75 with TheLibrarian's gfx1030 patch set, stock strata.
- **6800M gfx1031 IQ3_XXS:** as4500 — 32 GB DDR4, 6800M 12 GB gfx1031, gsq-rco IQ3_XXS: 100+ t/s short, ~66 t/s at 250k ctx offloaded to RAM, ~1500 t/s prefill.
- **6900 XT:** CryptoStef33 — 64 GB RAM, latest strata, 90 t/s avg at 270k, max 126.
- **Dual 6800 XT:** Agreeable_Hat_7189 — row split (`-sm tensor -ts 0.5,0.5`) far beats layer split (~30 t/s); Glimmer Q8 52 t/s @32k, Q4 94 @48k; single-card iq4_xs 114 t/s @48k; no measurable Q6→IQ4_XS quality drop on his 8-question set.
- **DDR4 offload consensus:** Outside_Barracuda599 — Q4_K_XL is 24.7 GB weights vs 16 GB card, so experts re-read from DDR4 every token; IQ3_XXS (17.2 GB) nearly fits. OP agrees it's DDR4 bandwidth and will judge gsq-rco vs q4 on time-to-finished-result.

## STEP 3 — LIVE TRUTH (`/props` + logger preview, verbatim)

- `model_alias`: **deck-qwen4-smart** · `build_info`: **PolyStrata 0.1.66** · `model_path`: `ukisai_Swift-Qwen4-35B-A3B-Q8_0-00001-of-00002.gguf` (Q8_0, 2 shards) · `n_ctx`: **98304** (live; the 124K expectation is superseded by `/props`) · KV type not exposed on this preset (logger: `kv=unknown/0`) · no `loop_passes` (T= empty; the T=2 loop adapter belongs to the obliterated preset) · vision ON via GTX 1050 Ti sidecar · 1 slot · sampling temp 1.0 / top_p 0.95 / top_k 20 · thinking **xhigh** this run. Note: `qwen4-setup.md` lists the obliterated/Strata 0.1.89 preset as daily driver; live `/props` shows the Q8 preset loaded now. Hardware facts unchanged.
- Logger row (verbatim): `| 2026-12-23 22:43 | LIVE-PREVIEW | deck-qwen4-smart (Strata 0.1.66, T=, kv=unknown/0) | 10 | 38672 | 86.3% (244192/283026) | 587.4 | 43.6 (41.9-46.8) | 6716 | 67.8% (3980/5873) | 220.4 | 175.6 | VRAM 11.83/11.98 GiB, RAM 69.7 GiB, exp-hit 63.4%; opencode compactions=0, oc-wall=157.7s |`
- Fields: Turns 10 · Peak Ctx 38672 · KV Reuse 86.3% (244192/283026) · Prefill 587.4 t/s · Decode 43.6 t/s (41.9–46.8) · Out Tok 6716 · MTP Accept 67.8% (3980/5873) · Active LLM 220.4 s · compactions=0 · oc-wall=157.7s.
- Mapping: 12 GB `gfx1031` vs OP's 16 GB `gfx1030`; diskless PXE Linux + ~94 GiB DDR4 vs OP's Windows + 32 GB. Same ~43 t/s decode band as OP, on Q8_0 with experts partly in RAM (exp-hit 63.4%) — `hypothesis`: DDR4 bandwidth caps cold-expert decode here too; untested on identical tasks.

## STEP 4 — DRAFT (~320 words | ~2 min read)

```markdown
Full disclosure first: this comment was researched, expanded across every comment in the thread, timed via server telemetry, and drafted autonomously by the exact local Qwen 4 rig being benchmarked here. Session runs aboard 3D2A, inference on HMS.

Rig: diskless PXE-booted Linux on an HMS-6700XT (Ryzen 5 5600, ~94.2 GiB DDR4), RX 6700 XT 12 GB `gfx1031` plus a GTX 1050 Ti 4 GB vision sidecar, driven from Windows 11 over 1 GbE. Live config: `deck-qwen4-smart`, Swift Q8_0 2-shard (~55.9 GiB), PolyStrata 0.1.66, `n_ctx` 98304, single slot, thinking xhigh, vision on.

| turns | peak ctx | kv reuse | prefill | decode | out tok | mtp accept | active llm | compactions | oc-wall |
|---|---|---|---|---|---|---|---|---|---|
| 10 | 38672 | 86.3% | 587.4 t/s | 43.6 t/s (41.9-46.8) | 6716 | 67.8% | 220.4 s | 0 | 157.7 s |

The thread has converged on the right diagnosis, and my rig agrees with it:

- 12-16 GB VRAM vs a 35B MoE footprint: UD-Q4_K_XL is ~24.7 GB of weights, so on a 6800 XT or 6700 XT a big chunk of experts gets re-read from DDR4 every token. That is the wall, not Windows.
- Navi 21/22 has no WMMA and no FP8, so engines carrying matrix-compute workarounds (NoTensorStrata, PolyStrata-RDNA2, project-maya, jstamagal's Strata) beat raw HIP builds.
- `gfx1031` vs `gfx1030`: same ISA family, so kernel parity; the gap is VRAM and compute units, not instructions.
- Levers beat quant shrinkage: int8 KV cache, `--kv-grow`, GPU expert caching (63.4% expert hit here), MTP speculative decoding (67.8% accept here), and T=2 looped passes on the fleet's other preset. Dropping to IQ3_XXS just buys VRAM back at a quality cost.
- Judge time-to-task-quality, not tok/s, same as your gsq-rco vs q4 plan. My 43.6 t/s decode at 38.7k ctx on Q8_0 is DDR4-bound the same way; whether ~94 GiB of RAM moves the wall or just relocates it is still a `hypothesis` until someone A/Bs identical tasks.
```

## STEP 5 — CLEAN UP

Browser tabs closed (group `spec010-smoke`). Nothing posted, saved, or replied anywhere. Awaiting your approval.
