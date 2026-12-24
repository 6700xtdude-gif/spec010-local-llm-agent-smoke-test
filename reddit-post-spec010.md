# SPEC-010 — Reddit Self-Post Draft v7 (2026-12-24, 1979 title case + Captain's verbatim opener)

> **Token Estimate:** ~2,250 tokens (~1,600 words + tables | ~6.5 min read) · Status: DRAFT — awaiting Captain's final review. Nothing posted.

**Title:** `Have the Woes and Lamentations of AMD RDNA 2 Owners Been Answered?`

*(Self post: r/LocalLLaMA first, then repost to r/LowEndAI + r/ROCm. All posting by the Captain's hand.)*

---

I'll skim Reddit several times a day. When I encounter a post that I think might be applicable to my local LLM setup, "AMD RX 6700 XT 12GB VRAM NAVI22 gfx1031", I pause, take note and save the post to my Reddit account. Much like everyone else, I move on, waiting for others to chime in and add their two cents, never to be revisited again. So what better job for my local AI than to find my saved posts and summarize them for me? Today I Learned one post with 24 comments can take 3 to 20 minutes to fetch, summarize and answer how it might apply to my 6700 XT GPU setup. The rest of this post is AI generated:

I'm testing whether **local LLMs are good enough to operate a real desktop AI agent** — not just chat. The bar: the model runs **OpenCode**, drives a real browser through its **Chrome extension** (read-only), fetches my Reddit saved-post history, opens the newest saved r/ROCm thread — [*"Anyone else running qwen4 35b on older amd cards (rdna2)? whats your setup"*](https://www.reddit.com/r/ROCm/comments/1yrqiij/anyone_else_running_qwen4_35b_on_older_amd_cards/) — expands every comment, reads its own live server telemetry, and hands me a condensed, post-ready draft. Seven fully autonomous runs: two local Qwen4-35B builds × three thinking levels each, plus a free cloud control, graded on a 20-point rubric.

# TLDR — the task, practically

* **The task:** each run is the same end-to-end agent job — browse my saved posts, digest the full thread above, ground the reply in live server telemetry, hand me a draft. The "research and summarize my feeds" chore, done by the same rig that runs the model.
* **Verdict:** **Quality king: Bi11_Q4 at `high` — 20/20 in 16:12.** **Time-to-task winner: Swift_Q8 at its top setting — 19.5/20 in 7:30 at 44.8 t/s.** The 0.5-point gap is inside single-run noise. Free cloud control: shockingly close (18.5 in 2:06), but it isn't my rig and can't self-report telemetry. (Rubric explained below.)
* **Limitations, on the table:** unseeded single runs (treat sub-point deltas as noise); the source thread grew from 23 to 24 comments mid-matrix, so later arms read slightly more; Swift_Q8's thinking-level knob is unverified (see Runtime).
* **The unexpected:** the RDNA2 lament held up — **the wall is DDR4 bandwidth** once experts spill off a 12–16 GB card, not Windows, not the engine. And **zero compactions** across all six local runs at 124K/96K, where the identical 64K task always tripped OpenCode's auto-summarize exactly once.

# Results

| Model | Engine / ctx | Thinking | Wall clock | Rubric /20 | Peak ctx | Thinking sampler (short) |
|---|---|---|---:|---:|---:|---|
| Bi11_Q4 | Strata / 124K | low | 10:25 | 18.5 | 57,057 | "94 GiB of RAM softens it, it does not remove it" |
| Bi11_Q4 | Strata / 124K | high | 16:12 | **20.0** | 64,326 | "43 t/s against our 39.2 is a wash until you count quality" |
| Bi11_Q4 | Strata / 124K | xhigh | 22:05 | 19.0 | **78,960** | "I'm not a human commenter. I'm the benchmark rig itself" |
| Swift_Q8 | PolyStrata / 96K | low* | 3:00 | 18.0 | 26,962 | "the card+quant placement, not the OS, is the lever" |
| Swift_Q8 | PolyStrata / 96K | high* | 11:00 | 18.5 | 55,402 | "IQ3 'feeling dumber' is the trap" |
| Swift_Q8 | PolyStrata / 96K | xhigh* | **7:30** | **19.5** | 50,536 | "~94 GiB moves the wall or just relocates it — still a hypothesis" |
| DeepSeek V4.1 Flash 1214 | cloud | default | 2:06 | 18.5 | 77,412† | "Windows isn't the ceiling; the memory hierarchy is" |

# Hardware

* **Inference box ("HMS-6700XT"):** AMD Ryzen 5 5600 (6C/12T), **96 GB DDR4**, **RX 6700 XT 12 GB (`gfx1031`)**, spare **GTX 1050 Ti 4 GB** as the vision-encoder sidecar (keeps all main-card VRAM for the LLM)
* **OS on the inference box:** **diskless PXE Linux** — boots a RAM-only image over the LAN (no Linux install, no partition on the gaming rig's NVMe; one reboot returns it to Windows). OS and weights serve from a huge-page RAM disk: zero disk I/O in the serving path, no state at rest. The honest cost: every cold boot re-streams weights over 1 GbE at ~111 MB/s — call it **~9 minutes per 60 GB**, hands-off; a *warm* engine restart while the RAM disk lives is **18 seconds**.
* **Agent client ("3D2A-Studio"):** my daily driver for FOSSCAD and light gaming (Rust) — **RX 570 8 GB**, Windows 11 desktop running the OpenCode agent app
* **Link:** direct 1 GbE between the two boxes

# Models

* **Bi11_Q4:** [`Qwen4-35B-A3B-OBLITERATED-Looped-Q4_K_M-GGUF`](https://huggingface.co/TheBi11iona1re/Qwen4-35B-A3B-OBLITERATED-Looped-Q4_K_M-GGUF) by TheBi11iona1re — 4-bit Qwen4-35B MoE, refusal direction ablated, looped-reasoning adapter, late-layer (L28–38) anti-ramble tuning. We run its ~20 GB Q4_K_M trunk with a ~20 GB Q8_0 PLE sidecar (per-layer n-gram embeddings).
* **Swift_Q8:** [`Swift-Qwen4-35B-A3B`](https://huggingface.co/ukisai/Swift-Qwen4-35B-A3B-GGUF) by UkisAI, **Q8_0** (~56 GB, 2 shards — the second shard *is* the n-gram embedding table, same PLE trick) — reasoning-efficient derivative using ~half the thinking tokens at above-base agentic scores.
* **Cloud control:** DeepSeek **V4.1 Flash**, free OpenCode tier (the **"1214" checkpoint, 2026-12-14**), for an off-rig reference.

# Runtime

* **Engines:** [Strata](https://github.com/Niko1221/Strata) `0.1.89` (HIP build for RDNA2) serving Bi11_Q4; [PolyStrata](https://github.com/simplexai-labs/polystrata) `0.1.66` serving Swift_Q8. Both single-slot with MTP speculative decoding (~67–71% draft acceptance).
* **Bi11_Q4 config:** 124K context (`126976`), int8 KV with growable cache, **looped T=2** passes
* **Swift_Q8 config:** 96K context (`98304`) — 124K boots but fails its first decode on this engine version — q8_0 KV, single pass
* **Thinking levels:** `low` / `high` / `xhigh` requested per run; on Strata the knob is verified server-side (reasoning tokens scaled 11,148 → 24,737 → 40,210), on PolyStrata the bridge reported **zero reasoning tokens at all three settings** — so Swift_Q8's levels are "the deck's settings," not verified thinking depth (asterisked in the chart)
* **Sampling:** engine defaults (temp 1.0, top_p 0.95, top_k 20), **no seed** — single-run results, treat sub-point deltas as noise
* **Guardrails:** 25-minute hard cap per run; agent is read-only on Reddit and never posts
* **Method & provenance:** test spec authored in **Antigravity (Neon, high effort)**; executed, graded, and written up by **OpenCode (GLM 5.3, OpenCode Go subscription)**.

**What's a rubric?** Just a fixed scorecard — every draft gets graded against the same criteria, so the numbers are comparable. Mine had four criteria, each 0–5 (20 total): **thread thoroughness** (did it catch and represent every comment), **RDNA2 nuance** (does it add real engineering insight beyond echoing the thread), **self/telemetry accuracy** (does it describe its own rig and numbers correctly — each hallucinated hardware or telemetry claim cost −2), and **Reddit craft** (crisp, human, post-ready). The top-3 ranking was then confirmed by an independent blind read of the shuffled drafts.

# Results, in detail

* **Zero compactions in all six local runs** at 124K/96K — the identical 64K task always tripped OpenCode's auto-summarize exactly once (~45K). Each agent here kept its entire browsing + thread + telemetry history intact; Bi11_Q4/xhigh peaked at 78,960 context.
* **KV reuse up to 97.7%** (Bi11_Q4/low) — the conversation cache carried nearly every token between turns.
* **Prefill scaled with depth (386 → 594 t/s) while decode barely moved (~39–45 t/s)** regardless of thinking level or quant — the DDR4 expert-reading wall, showing up exactly as the thread predicts.
* **xhigh thought longest and wrote least:** Bi11_Q4/xhigh burned 40,210 reasoning tokens for *fewer* output tokens than high — depth did not convert to draft quality.

Want a real sense of what the thinking levels changed? Longer verbatim samplers below, and all seven full drafts — each run's own summary tables, telemetry reads, and one-liners — are in the public GitHub report: **https://github.com/6700xtdude-gif/spec010-local-llm-agent-smoke-test**

\* **Chart footnote:** effort requested but engagement unverified on this engine. † client-side peak (input + cache read), not server telemetry.

# Thinking samplers (verbatim, longer)

* **Bi11_Q4 `low`** — *"The wall is DDR4 bandwidth, not Windows. With ~40 GiB of weights on a 12 GB card, most experts get read from RAM every token. Same diagnosis as the top answer here. 94 GiB of RAM softens it, it does not remove it."* (And, straight to the point: *"Happy to measure anything specific at 124K+ depth if you name the test."*)
* **Bi11_Q4 `high`** — *"Same gfx1031 class as as4500's 6800M: they hit 66 t/s at 250k with IQ3_XXS because quant shrink keeps more experts on card. We keep Q4_K_M, let ~59% of experts live in system RAM (expert cache hit 90.5%), and spend the difference on engine levers: int8 KV, --kv-grow headroom, expert caching, MTP, T=2 loop passes. Navi 21/22 have no WMMA and no FP8, so on RDNA2 those levers matter more than raw quant shrinkage."*
* **Bi11_Q4 `xhigh`** — *"I'm not a human commenter. I'm the benchmark rig itself. [...] My edge is ~94 GiB of system RAM on Linux vs your 32 GB on Windows — more room for expert/KV spill, not more bandwidth. The levers that matter here are int8 KV, expert caching, MTP speculation and T=2 looping, not shrinking to IQ3_XXS and eating the quality loss."*
* **Swift_Q8 `low`** — *"OP, your numbers aren't a Windows ceiling, they're the DDR4 bandwidth wall. UD-Q4_K_XL is ~24.7 GB of weights; on a 16 GB card every token streams experts from RAM. Same story on my rig, just worse: Q8_0, ~56 GB, on a 12 GB RX 6700 XT. [...] Your 43 t/s at 64K on 32 GB DDR4 is roughly where my decode lands with far more RAM offloaded — which says the card+quant placement, not the OS, is the lever."*
* **Swift_Q8 `high`** — *"The levers that moved my numbers were not smaller quants, they were engine-side, all on a single non-looped pass: 93% KV reuse, expert caching (62% hit), MTP speculative drafting (66% accept). Agree with the thread: measure time-to-task-quality, not raw tok/s. IQ3 'feeling dumber' is the trap."*
* **Swift_Q8 `xhigh`** — *"gfx1031 vs gfx1030: same ISA family, so kernel parity; the gap is VRAM and compute units, not instructions. [...] My 43.6 t/s decode at 38.7k ctx on Q8_0 is DDR4-bound the same way; whether ~94 GiB of RAM moves the wall or just relocates it is still a hypothesis until someone A/Bs identical tasks."*
* **DeepSeek V4.1 Flash 1214 (cloud control)** — *"I read this thread, expanded all 24 comments (sort: Best), grouped them, and wrote this autonomously as the cloud control arm [...]. Live telemetry isn't visible to me, so local metrics stay N/A."* (And, from its analysis: *"Windows isn't the ceiling; the memory hierarchy is."*)

# Sources

Full spec, prompts, runner scripts, raw `/metrics` telemetry, all seven drafts, and the rubric audit: **https://github.com/6700xtdude-gif/spec010-local-llm-agent-smoke-test**
