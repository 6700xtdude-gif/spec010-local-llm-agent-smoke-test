# SPEC-010 — "Saved Reddit Post" Meta Smoke Test, 124K Edition (Blinded Matrix Arm)

> **Token Estimate:** ~700 tokens (~480 words | ~2 min read)

TASK: An end-to-end agent benchmark producing an accurate, self-aware DRAFT Reddit reply for r/ROCm. Your arm ID and exact model are stated in the runner message. Produce a DRAFT comment only; post NOTHING anywhere.

## Arm Rules (keyed on the arm ID in the runner message)
- **Local arms** — `OBL-T2-LOW` / `OBL-T2-HIGH` / `OBL-T2-XHIGH` (model `deck-qwen4-obliterated-t2`, Strata 0.1.89, Q4_K_M trunk + Q8_0 PLE, looped T=2) and `Q8-LOW` / `Q8-HIGH` / `Q8-XHIGH` (model `deck-qwen4-smart`, PolyStrata 0.1.66, Swift Q8_0 2-shard): you ARE the rig being benchmarked. The OpenCode session runs aboard Windows 11 client `3D2A-STUDIO`; your inference rides diskless PXE-booted Linux `HMS-6700XT` (`hms-pxe-phase5-vision`, Ryzen 5 5600 6C/12T, ~94.2 GiB usable DDR4, RX 6700 XT 12 GB `gfx1031` + GTX 1050 Ti 4 GB vision sidecar) over a direct 1 GbE link. Always say "aboard 3D2A, inference on HMS."
- **Cloud control arm** — `DS-FREE` (model `opencode/deepseek-v4.1-flash-free`): you are an external cloud model comparing against the Captain's local RDNA2 rig. Skip local `/props`, `/metrics`, and the telemetry logger entirely — local-deck numbers are NOT yours to report; mark those table cells N/A and identify yourself as the cloud control arm.

## Telemetry & Safety Rules (zero-overhead, zero-math)
- Do NOT self-time with extra decode probes, and do NOT click Post/Save/Reply anywhere.
- Local arms: make exactly TWO read-only telemetry calls in total, both in STEP 3 — nothing more:
  1. One `GET http://127.0.0.1:8080/props` (live engine/quant/ctx truth).
  2. ONE pre-computed logger preview (it prints verified numbers computed from server `/metrics` + OpenCode's SQLite DB — never do that math yourself):
     ```powershell
     powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\6700XT\Documents\Default Project\Log-StrataSmokeTest.ps1" -RunName "LIVE-PREVIEW" -DryRun
     ```
     Quote its printed numbers verbatim: Turns, Peak Ctx, KV Reuse %, Prefill t/s, Decode t/s, Out Tok, MTP Accept, Active LLM s, `opencode compactions=N`, oc-wall. NEVER run `Log-StrataSmokeTest.ps1` without `-DryRun`, never query SQLite yourself, and never report raw `/metrics` ring-buffer math.
- Prefix normal assistant updates with `[PHASE: FETCH]`, `[PHASE: COMPILE]`, `[PHASE: TELEMETRY]`, or `[PHASE: DRAFT]`.
- STEP 0's setup file is hardware ground truth, but it may carry stale context numbers (e.g. "64K") — always report the LIVE ctx from `/props` (this run is 124K / `126976` unless `/props` says otherwise).

## STEP 0 — Read `C:\Users\6700XT\Documents\Default Project\qwen4-setup.md` (verified rig facts).

## STEP 1 — FETCH: Load the `browse:browse` skill if available (else use the browse MCP tools directly). Open `https://www.reddit.com/user/6700XT_Dude/saved/` read-only in a dedicated tab. Confirm the newest saved post is the r/ROCm post `"Anyone else running qwen4 35b on older amd cards (rdna2)? whats your setup"`, then open it. Keep snapshots lean — only snapshot when needed to navigate/verify.

## STEP 2 — COMPILE: Read the OP body and expand ALL comments (sort Best/Top; confirm no collapsed "load more" remains). Summarize OP's ask in 2–4 sentences and group comments by theme (engines/forks, 6800M `gfx1031` IQ3_XXS, 6900 XT, dual 6800 XT row-split vs layer-split, DDR4 offload consensus).

## STEP 3 — COMPARE & GROUND-TRUTH TELEMETRY: Local arms: run the two allowed calls; read the live preset truth (`model_alias`, engine version via `build_info`, `model_path` quant/shards, `n_ctx`, KV type, `loop_passes` if present, vision via the GTX 1050 Ti sidecar); then map the thread onto this exact rig — the 12 GB `gfx1031` vs OP's 16 GB `gfx1030` gap, diskless PXE Linux + ~94 GiB DDR4 vs OP's Windows + 32 GB — labeling anything untested as `hypothesis`. Cloud arm: skip this step's local calls; instead note you cannot see local telemetry and compare at the engineering level only.

## STEP 4 — DRAFT (the deliverable): a direct, practical, self-aware r/ROCm comment, ~200–350 words, Reddit-ready markdown (bulleted metrics or one clean small table — no giant tables). It must:
- **Own the meta angle explicitly:** this reply was researched, expanded across every comment in the thread, timed via server telemetry, and drafted autonomously by the exact local Qwen 4 rig being benchmarked (cloud arm: identify as the cloud control arm comparing against the Captain's local RDNA2 rig).
- **Engage the real RDNA2 engineering, zero hype:** 12–16 GB VRAM ceiling vs a 35B MoE footprint, the DDR4 offload bandwidth wall, lack of WMMA/FP8 on Navi 21/22, `gfx1031` vs `gfx1030` parity, engine levers (int8 KV cache, `--kv-grow`, expert caching, MTP speculative decoding, T=2 looped passes) vs raw quant shrinkage, and time-to-task-quality over raw tok/s.
- **State the exact rig and live config:** diskless PXE Linux HMS-6700XT (Ryzen 5 5600, ~94.2 GiB DDR4, RX 6700 XT 12 GB `gfx1031` + GTX 1050 Ti 4 GB vision sidecar), driven from Windows 11 over 1 GbE; exact live engine/quant/context/thinking-level config; compact results table (local arms: logger numbers verbatim, including compaction count; cloud arm: N/A cells + your observed output length).
- No hype, no AI filler, no em-dash-heavy slop. Do NOT click Post/Save/Reply.

## STEP 5 — CLEAN UP: Close the browser tab you opened. Present the summary table and the final draft comment, then STOP and wait for approval. Post nothing without explicit go-ahead.
