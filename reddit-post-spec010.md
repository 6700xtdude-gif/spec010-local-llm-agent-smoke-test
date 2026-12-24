# SPEC-010 — Reddit Post Draft (reader-facing, legend + method + results table)

> **Token Estimate:** ~900 tokens (~640 words | ~2.5 min read + table) · Status: DRAFT — nothing posted.

**Suggested title:** `I let my local Qwen 4 rigs browse my Reddit, read a whole r/ROCm thread, and draft the reply themselves — 7 autonomous runs, 3 thinking levels, results inside`

---

## The lead-in — what this smoke test actually is

I'm testing whether **local LLMs are good enough to operate a real desktop AI agent** — not just chat. The bar: the model has to run **OpenCode** (an open-source agent app), drive a browser through its **Chrome integration**, log into-fetch my Reddit account's **saved-post history**, open the newest saved r/ROCm thread, expand **every comment**, pull its own live inference telemetry, and hand me a **condensed, post-ready draft**. Every row below is one fully autonomous run of that exact task. A blind 20-point rubric scored each draft.

## Setup legend (because my hostname shorthand confuses everyone)

- **Agent client ("3D2A"):** a Windows 11 desktop running the OpenCode agent app. The model drives a real browser via OpenCode's Chrome extension — read-only, it never posts anything.
- **Inference box ("HMS"):** a second PC that boots **diskless over the network — "PXE Linux"** (no disk, OS + model live in RAM): Ryzen 5 5600, 96 GB DDR4, **RX 6700 XT 12 GB (`gfx1031`)**, with a spare **GTX 1050 Ti 4 GB** serving as the vision-encoder sidecar so all main-card VRAM goes to the LLM. The two boxes talk over a plain 1 GbE LAN.
- **The models:** Qwen4-35B-A3B (MoE) in two builds —
  - **Q4_K_M + Q8_0 PLE (~40 GB)** on Strata 0.1.89, looped T=2 passes, **124K context**;
  - **Swift Q8_0 (~56 GB)** on PolyStrata 0.1.66, single pass, **96K context** (124K won't boot on this engine — details in the repo).
- **Method, honestly:** each run is one headless OpenCode session on one model + one thinking level (low / high / xhigh). Sampling was engine defaults (temp 1.0, top_p 0.95, top_k 20), **no seed** — so treat rubric deltas under ~1 point as single-run noise. A free-tier cloud DeepSeek ran as control.

## Results

| Model (quant) | Engine / ctx | Thinking | Wall | Draft /20 | Decode t/s | Reasoning tok |
|---|---|---|---:|---:|---:|---:|
| Qwen4-35B Q4_K_M+Q8_0 PLE | Strata 0.1.89 / 124K | low | **10:25** | 18.5 | 39.4 | 11,148 |
| Qwen4-35B Q4_K_M+Q8_0 PLE | Strata 0.1.89 / 124K | high | **16:12** | **20.0** | 39.8 | 24,737 |
| Qwen4-35B Q4_K_M+Q8_0 PLE | Strata 0.1.89 / 124K | xhigh | **22:05** | 19.0 | 39.6 | 40,210 |
| Qwen4-35B Swift Q8_0 | PolyStrata 0.1.66 / 96K | low | **3:00** | 18.0 | 43.9 | 0* |
| Qwen4-35B Swift Q8_0 | PolyStrata 0.1.66 / 96K | high | **11:00** | 18.5 | 43.7 | 0* |
| Qwen4-35B Swift Q8_0 | PolyStrata 0.1.66 / 96K | xhigh | **7:30** | **19.5** | 44.8 | 0* |
| DeepSeek v4.1-flash (free, cloud control) | — | default | **2:06** | 18.5 | — | 8,047 |

\* The PolyStrata bridge reports zero reasoning tokens at every effort setting — I can't verify the knob actually engaged there (one reason I hedge on "xhigh" for the Q8 row).

**Zero compactions in all six local runs** at 124K/96K — the same task always tripped OpenCode's auto-summarize once at 64K context. That's the quiet headline: the agent kept its whole browsing + thread + telemetry history intact.

## A peek into the different "thinkers"

- **Q4 / low:** straight to work, most tool turns (43), leanest reasoning — a competent junior.
- **Q4 / high:** the synthesizer — best nuance, cleanest table, the 20/20.
- **Q4 / xhigh:** thought longest (40K reasoning tokens), wrote *less*, took 2× the wall. Depth didn't convert to draft quality here.
- **Q8 / low:** terse and fast, skipped depth.
- **Q8 / high:** solid engineering take, wordiest output.
- **Q8 / xhigh:** the surprise — most complete thread compilation, sharpest one-liners, in 7:30. **Time-to-task winner.**
- **Cloud control:** honestly flagged it couldn't see my local telemetry — structurally spot-on, but it isn't my rig.

## Verdict

**Quality king:** Q4_K_M build at **high**. **Time-to-task winner:** Q8_0 at its top effort (7:30, 19.5/20, 45 tok/s) — with the caveat that its thinking-level attribution is unverified. RDNA2-wise nothing changed: the wall is DDR4 bandwidth once experts spill off a 12–16 GB card; engine levers (int8 KV, expert caching, MTP speculative decoding) beat raw quant shrinkage; judge time-to-task-quality, not tok/s.

**Full sources — prompt, runner scripts, telemetry logs, all seven drafts, and the rubric — are on my GitHub:** `https://github.com/6700xtdude-gif/spec010-local-llm-agent-smoke-test`
