# SPEC-010 — Can a local Qwen 4 rig run a real desktop AI agent end-to-end?

> **Token Estimate:** ~450 tokens (~320 words | ~1.5 min read) · 2026-12-23

Seven fully autonomous agent runs: a local Qwen4-35B MoE (two quant builds, three thinking levels each, plus one free cloud control) had to operate the **OpenCode** desktop agent app, drive a real browser via its Chrome integration to fetch my Reddit saved-post history, open the newest saved r/ROCm thread, expand every comment, read its own live inference telemetry, and draft a post-ready reply. Blind 20-point rubric, zero posts made.

## Setup

- **Agent client:** Windows 11 desktop running OpenCode (open-source agent app); model drives the browser read-only via the OpenCode Chrome extension.
- **Inference box:** diskless PXE-booted Linux (OS + weights in RAM, no disk) — Ryzen 5 5600, 96 GB DDR4, RX 6700 XT 12 GB (`gfx1031`), GTX 1050 Ti 4 GB as vision-encoder sidecar, linked over 1 GbE.
- **Models:** `Qwen4-35B-A3B` — Q4_K_M trunk + Q8_0 PLE (~40 GB, Strata 0.1.89, looped T=2, 124K ctx) and Swift Q8_0 (~56 GB, PolyStrata 0.1.66, 96K ctx; 124K fails to boot on this engine — see `results/GATE0B.json`).

## File map

| Path | Contents |
|---|---|
| `SPEC-010-smoke-test-124k-matrix.md` | Full test spec (objective, gates, matrix, rubric) |
| `smoke-test-prompt-spec010.md` | The exact prompt every arm executed |
| `smoke-test-prompt.md` | Original 64K-era prompt (lineage) |
| `scripts/` | Runner (`Run-Spec010Matrix.ps1`), draft extractor, telemetry logger |
| `smoke-test-log.md` | Server-side telemetry log — 64K baselines + all 7 arm rows |
| `metrics/` | Raw `/metrics` JSON snapshots per local arm |
| `results/` | Per-arm JSON (model, wall, compactions, token counts) + gate records |
| `drafts/` | The 7 extracted final drafts, unblinded |
| `blinded_drafts.md` + `blinding_key.json` | Blind review pack + label key |
| `summary.md` | Full results, 20-point rubric audit, verdicts |
| `reddit-post-spec010.md` | The reader-facing post this data backs |
| `runner.log` | Runner-level timeline of the whole matrix |
| `phase6-nvme-lowendlocalai-addendum.md` | 2026-12-25 follow-up: Phase-6 read-only NVMe `MODEL_VAULT` + Strata 0.1.93 `r/LowEndLocalAI` smoke tests (3 runs, winning prompt, raw draft & cloud audit) |
| `phase6-turns/` | Per-turn `/metrics` tables for the 2026-12-25 Phase-6 runs |

## Caveats (in the data, on purpose)

- **No seed**; sampling at engine defaults (temp 1.0, top_p 0.95, top_k 20). Single-run results — treat sub-point rubric deltas as noise.
- The source thread grew from **23 to 24 comments mid-matrix** (~run 4), so later arms read slightly more input.
- The PolyStrata bridge reports **0 reasoning tokens** at every effort setting — thinking-level attribution on the Q8 build is unverified.
- Cloud control ran on the provider's own defaults (not observable) by design.

No credentials, keys, or private data in this repo; the only auth string anywhere is the `local-pxe` placeholder for the local OpenAI-compatible bridge.
