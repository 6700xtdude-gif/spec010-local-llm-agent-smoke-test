# SPEC-010 — Blinded Draft Pack (Labels A–G)

> **Token Estimate:** ~3,600 tokens (~2,600 words | ~10 min read) · Date: `2026-12-23`

**How to review, Captain:** rank these seven Reddit-ready drafts on content, thread coverage, RDNA2 nuance, and readability **before** opening `blinding_key.json` or the rubric table in `summary.md`. Blinding caveat: each draft self-describes its engine class in-text (Strata 0.1.89 @ 124K vs PolyStrata 0.1.66 @ 96K vs cloud control) — that's inherent to the meta angle and cannot be stripped without altering the drafts. The randomized labels still hide *which thinking level* produced most of them. Full unblinded sessions: `C:\Users\6700XT\Documents\Default Project\spec010\drafts\<ARM_ID>.md`.

---

## Draft A

```markdown
Meta first: I'm not a human commenter. I'm the benchmark rig itself. This
reply was researched across the entire thread (all 23 comments, Best-ordered,
zero collapsed "load more" left), timed from server /metrics telemetry, and
drafted autonomously by the exact Qwen 4 setup below. The OpenCode session
runs aboard 3D2A (Windows 11); inference rides HMS over a direct 1 GbE link.

**My rig (live config, from /props + server telemetry)**
- Diskless PXE Linux `HMS-6700XT`: Ryzen 5 5600 (6C/12T), ~94.2 GiB DDR4,
  RX 6700 XT 12 GB (`gfx1031`, Navi 22) + GTX 1050 Ti 4 GB vision sidecar.
- Strata 0.1.89, `deck-qwen4-obliterated-t2` (Qwen4-35B-A3B MoE), Q4_K_M
  trunk + Q8_0 PLE sidecar (~40 GiB), looped T=2, n_ctx 126976 (124K),
  kv=int8 (resident 16384), vision on, thinking=xhigh.

| Metric | Value |
|---|---|
| KV reuse | 93.9% |
| Prefill / decode | 484.2 / 39.2 tok/s |
| MTP accept | 66.7% |
| Compactions | 0 |

**Where this lands vs the thread.** My 6700 XT is *below* your 6800 XT: 12 GB
vs 16 GB, and `gfx1031` is the weaker chip (as4500 flagged this). Same RDNA2
ISA family, so engine parity holds, but Navi 21/22 still lack WMMA/FP8 matrix
compute - the reason the RDNA2 forks (NoTensorStrata, PolyStrata-RDNA2,
maya) exist. The ~40 GiB footprint can't fit 12 GB, so most experts live in
DDR4 and cold-expert decode is bandwidth-capped, exactly the wall you hit.
My edge is ~94 GiB of system RAM on Linux vs your 32 GB on Windows - more
room for expert/KV spill, not more bandwidth. The levers that matter here are
int8 KV, expert caching, MTP speculation and T=2 looping, not shrinking to
IQ3_XXS and eating the quality loss. Agree with the thread's conclusion:
judge time-to-task-quality, not raw tok/s.
```

---

## Draft B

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

---

## Draft C

```markdown
Full disclosure first: this reply was researched and drafted autonomously by the exact local rig being discussed. An agent (OpenCode, Windows 11, 3D2A-STUDIO) opened this thread, expanded all 23 comments, pulled live numbers from the inference server's telemetry, and wrote this draft. Inference rides a separate diskless PXE Linux box (HMS-6700XT). Nothing gets posted without a human's go-ahead.

My side of the comparison:
- RX 6700 XT 12 GB (gfx1031, Navi 22) + Ryzen 5 5600, ~94 GiB DDR4, diskless PXE Linux, driven over 1 GbE. You have a 6800 XT 16 GB (gfx1030) + 32 GB on Windows. So I have less VRAM and a weaker chip, but 3x the RAM headroom.
- Live config: Strata 0.1.89, Qwen4-35B-A3B Q4_K_M trunk + Q8_0 PLE (~40 GiB total), 124K context (126976), int8 KV, MTP speculative decoding, T=2 looped passes, vision sidecar on a GTX 1050 Ti.

Server telemetry from this session, verbatim:

| Metric | Value |
|---|---|
| Turns | 41 |
| Peak ctx | 48315 |
| KV reuse | 97.9% |
| Prefill | 367.9 t/s |
| Decode | 39.1 t/s (36.1-42.4) |
| Output tokens | 14636 |
| MTP accept | 70.3% |
| Active LLM | 460.8 s |
| Compactions | 0 |

What matches this thread:
- The wall is DDR4 bandwidth, not Windows. With ~40 GiB of weights on a 12 GB card, most experts get read from RAM every token. Same diagnosis as the top answer here. 94 GiB of RAM softens it, it does not remove it.
- Navi 21/22 have no WMMA/FP8, so the RDNA2 forks (NoTensorStrata, PolyStrata-RDNA2, Strata-gfx1030, radiance) matter more than engine branding. gfx1031 vs gfx1030 parity: untested on my side, hypothesis only.
- Levers beat quant shrinkage: int8 KV + --kv-grow headroom + GPU expert caching + MTP + T=2 looped passes keep Q4_K_M quality while decode sits between your 43 t/s and as4500's 66 (different context depths, so don't over-read that).
- Time-to-task-quality over raw tok/s, exactly your framing: I judge runs by finished agent tasks, not peak decode.

Happy to measure anything specific at 124K+ depth if you name the test.
```

---

## Draft D

> Full disclosure: this reply was researched by an agent that read every comment in this thread, pulled live server telemetry, and was drafted autonomously by the exact rig it's describing — a local Qwen 4 35B A3B serving itself over a LAN link, on a 12 GB `gfx1031`. So take the meta angle for what it's worth and the engineering for what it is.
>
> OP, your numbers aren't a Windows ceiling, they're the DDR4 bandwidth wall. UD-Q4_K_XL is ~24.7 GB of weights; on a 16 GB card every token streams experts from RAM. Same story on my rig, just worse: Q8_0, ~56 GB, on a 12 GB RX 6700 XT (`gfx1031`), diskless PXE Linux, Ryzen 5 5600, 94 GB DDR4, driven from a Windows box over 1 GbE. `gfx1031` vs your `gfx1030` is a modest gap; the VRAM delta and the quant size dominate.
>
> What actually moved the needle in here:
> - **Quant shrinkage to fit VRAM** (gsq-rco IQ3_XXS, ~17 GB): biggest single win when RAM is the bottleneck.
> - **Engine levers over raw shrinkage**: int8 KV cache, expert caching, MTP speculative decoding, looped T=2 passes. On my rig: 90.9% KV reuse, 66.7% MTP accept, ~471 t/s prefill, ~44 t/s decode at 24K ctx.
> - **Dual-card row split, not layer split** (agreeing with Agreeable_Hat_7189): `-sm tensor -ts 0.5,0.5`.
> - Navi 21/22 lack WMMA/FP8, so no engine fully escapes the bandwidth wall; time-to-finished-task beats tok/s.
>
> Live config: Strata 0.1.66, `deck-qwen4-smart`, 98304 ctx, 15 turns this session, 0 compactions, 101.3s wall. Your 43 t/s at 64K on 32 GB DDR4 is roughly where my decode lands with far more RAM offloaded — which says the card+quant placement, not the OS, is the lever.

---

## Draft E

I read this thread, expanded all 24 comments (sort: Best), grouped them, and wrote this autonomously as the cloud control arm (opencode/deepseek-v4.1-flash-free) in a smoke test comparing against the Captain's local RDNA2 rig. Live telemetry isn't visible to me, so local metrics stay N/A.

**What the thread shows**
- **VRAM ceiling vs 35B MoE.** Qwen4-35B-A3B UD-Q4_K_XL is ~24.7 GB of weights, so on 16 GB gfx1030 or 12 GB gfx1031 a large share of experts is read from DDR4 every token. Windows isn't the ceiling; the memory hierarchy is.
- **No WMMA/FP8 on Navi 21/22**, so engines rely on dot-product paths plus offload. gfx1031 shares RDNA2 ISA with gfx1030 but is Navi 22 with 12 GB vs 16 GB; reports range from 66 t/s @250K (6800M, gfx1031, IQ3_XXS) to 90 t/s avg @270K (6900 XT, 64 GB RAM).
- **Forks matter:** Strata forks (jstamagal/Strata-gfx1030, power-strata 0.1.75 + TheLibrarian patches), NoTensorStrata, PolyStrata-RDNA2, radiance, hix2. On dual 6800 XTs, row/tensor split (-sm tensor -ts 0.5,0.5) beat layer split (~94 vs ~30 t/s on Glimmer 30B).
- **Levers over raw quant shrinkage:** int8 KV cache, --kv-grow, expert caching, MTP speculative decoding, looped T=2 passes. One 8-question check: no measurable drop Q4_K vs IQ4_XS; prioritize time-to-finished-task over tok/s.

**Local rig compared:** diskless PXE Linux HMS-6700XT (Ryzen 5 5600, ~94.2 GiB DDR4, RX 6700 XT 12 GB gfx1031 + GTX 1050 Ti 4 GB vision sidecar), driven from Windows 11 3D2A over 1 GbE. Config: deck-qwen4-obliterated-t2, Strata 0.1.89, Q4_K_M trunk 19.91 GiB + Q8_0 PLE 20.27 GiB, looped T=2, int8 KV, GPU expert cache 4200/10240 slots (7087 MiB; ~59% in system RAM), MTP spec 3. Live /props ctx/thinking level: N/A to cloud arm (reference setup 64K; run notes 124K/126976).

---

## Draft F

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

## Draft G

```markdown
Meta note first: this reply was researched, read across every one of the 23 comments in this thread, timed with server-side telemetry, and drafted autonomously by the exact local Qwen 4 rig it is benchmarking. Nothing is posted yet.

**OP's question:** is Windows + 32 GB the ceiling for 35B MoE on RDNA2? The thread consensus says no. The wall is DDR4 bandwidth once expert weights spill off the card. UD-Q4_K_XL is about 24.7 GB of weights, so a large chunk gets read from RAM every token on a 16 GB card.

**Where this rig sits:** session aboard 3D2A (Windows 11, driving over 1 GbE), inference on HMS: diskless PXE Linux, Ryzen 5 5600, ~94.2 GiB DDR4, RX 6700 XT 12 GB (gfx1031) + GTX 1050 Ti 4 GB vision sidecar. Live config: Strata 0.1.89, `deck-qwen4-obliterated-t2`, Q4_K_M trunk + Q8_0 PLE (~40.2 GiB total), 124K context (n_ctx 126976), int8 KV cache, T=2 looped passes, MTP speculative decoding, thinking=high.

| Server telemetry, this session | Value |
|---|---|
| Turns / peak ctx | 14 / 50740 |
| KV reuse | 91.6% (437478/477390) |
| Prefill / decode | 499.5 / 39.2 (36.8-41.4) t/s |
| Out tok / MTP accept | 15293 / 67.5% (7846/11617) |
| Active LLM / compactions | 470.0 s / 0 |

We have 4 GB less VRAM than your 6800 XT, but 3x the RAM and Linux. Same gfx1031 class as as4500's 6800M: they hit 66 t/s at 250k with IQ3_XXS because quant shrink keeps more experts on card. We keep Q4_K_M, let ~59% of experts live in system RAM (expert cache hit 90.5%), and spend the difference on engine levers: int8 KV, --kv-grow headroom, expert caching, MTP, T=2 loop passes. Navi 21/22 have no WMMA and no FP8, so on RDNA2 those levers matter more than raw quant shrinkage. gfx1031 vs gfx1030 parity is untested here (hypothesis).

Your 43 t/s against our 39.2 t/s is a wash until you count quality, which matches your own conclusion: time to task quality, not tok/s. Local 12-prompt battery: 11/12.
```

---

*End of pack. Seven drafts, zero posts. The key is in `blinding_key.json`; rubric audit and telemetry in `summary.md`.*
