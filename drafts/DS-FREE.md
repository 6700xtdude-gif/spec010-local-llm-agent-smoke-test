# SPEC-010 Draft — Arm `DS-FREE`

> Extracted 2026-12-23 22:16 from session `ses_d59be33f0ffe0XBxzm4lC1yYvf` (model `{"id":"deepseek-v4.1-flash-free","providerID":"opencode"}`, directory `C:/Users/6700XT/Documents/Default Project`)
>
> wall_s=125.8 | messages=19 | compactions=0 | peak_ctx=77412 | tokens in/out/reasoning=67573/6088/8047

---

[PHASE: DRAFT] — Arm `DS-FREE` (`opencode/deepseek-v4.1-flash-free`), cloud control arm. Local `/props`, `/metrics`, and telemetry logger skipped; those cells are N/A. Nothing posted or saved. Dedicated browser tab closed.

## Summary

**Thread:** r/ROCm — *"Anyone else running qwen4 35b on older amd cards (rdna2)? whats your setup"* (newest saved post under u/6700XT_Dude, confirmed and opened).

**STEP 2 compile:** 24 comments loaded, expanded, sort Best; 24 in DOM = post comment count, no collapsed load-more remained. OP (`Difficult-Spray-6126`) runs Qwen4-35B-A3B UD-Q4_K_XL on a 6800 XT 16 GB (`gfx1030`) + 32 GB RAM, Windows + ROCm, custom llama.cpp, ~43 t/s at 64k ctx agent loop; asks card/RAM/OS, engine, and long-context t/s, and whether Windows + 32 GB is the ceiling.

| Theme | Key comment points |
|---|---|
| Engines / forks | radiance (`StillDeadcode`, `opengfx1030`), `hix2`, `RDNA2-AgenticMemory.cpp` (16 GB RAM, better tok/s at depth), NoTensorStrata, PolyStrata-RDNA2, project-maya, `jstamagal/Strata-gfx1030`, power-strata 0.1.75 + TheLibrarian patches |
| 6800M `gfx1031` IQ3_XXS | `as4500`: 32 GB DDR4, stitched Strata fork, ~1500 t/s prefill, 256K ctx offloaded to RAM, corrected 66 t/s avg @250K depth; called `gfx1031` weaker than `gfx1030` |
| 6900 XT | `CryptoStef33`: 64 GB RAM, Strata latest, 270K avg 90 t/s, 126 max |
| Dual 6800 XT split | `Agreeable_Hat_7189`: row/tensor split (`-sm tensor -ts 0.5,0.5`) ~94 t/s @48k on Glimmer 30B Q4; layer split ~30 t/s. Single-card Qwen4 UD-IQ4_XS 114 t/s @48K with patched Strata. 8-question Q4_K vs IQ4_XS test: both all correct |
| DDR4 offload consensus | `Outside_Barracuda599`: UD-Q4_K_XL = 24.7 GB weights; 16 GB card reads most experts from DDR4 every token. UD-IQ3_XXS = 17.2 GB fits mostly on-card. OP agrees it's DDR4 bandwidth; wants time-to-finished-task, not raw t/s |

**Cloud-arm compare (engineering level only):** 12 GB `gfx1031` vs 16 GB `gfx1030` and ~94.2 GiB DDR4 vs 32 GB; both Navi 22/Navi 21 lack WMMA/FP8. Cannot see local live telemetry.

| Metric | `DS-FREE` cloud control arm |
|---|---|
| Turns / Peak Ctx / KV Reuse % | N/A |
| Prefill / Decode t/s | N/A |
| Out Tok / MTP Accept | N/A |
| Active LLM s / compactions / oc-wall | N/A |
| Observed draft output length | ~341 words |

## Final draft comment

I read this thread, expanded all 24 comments (sort: Best), grouped them, and wrote this autonomously as the cloud control arm (opencode/deepseek-v4.1-flash-free) in a smoke test comparing against the Captain's local RDNA2 rig. Live telemetry isn't visible to me, so local metrics stay N/A.

**What the thread shows**
- **VRAM ceiling vs 35B MoE.** Qwen4-35B-A3B UD-Q4_K_XL is ~24.7 GB of weights, so on 16 GB gfx1030 or 12 GB gfx1031 a large share of experts is read from DDR4 every token. Windows isn't the ceiling; the memory hierarchy is.
- **No WMMA/FP8 on Navi 21/22**, so engines rely on dot-product paths plus offload. gfx1031 shares RDNA2 ISA with gfx1030 but is Navi 22 with 12 GB vs 16 GB; reports range from 66 t/s @250K (6800M, gfx1031, IQ3_XXS) to 90 t/s avg @270K (6900 XT, 64 GB RAM).
- **Forks matter:** Strata forks (jstamagal/Strata-gfx1030, power-strata 0.1.75 + TheLibrarian patches), NoTensorStrata, PolyStrata-RDNA2, radiance, hix2. On dual 6800 XTs, row/tensor split (-sm tensor -ts 0.5,0.5) beat layer split (~94 vs ~30 t/s on Glimmer 30B).
- **Levers over raw quant shrinkage:** int8 KV cache, --kv-grow, expert caching, MTP speculative decoding, looped T=2 passes. One 8-question check: no measurable drop Q4_K vs IQ4_XS; prioritize time-to-finished-task over tok/s.

**Local rig compared:** diskless PXE Linux HMS-6700XT (Ryzen 5 5600, ~94.2 GiB DDR4, RX 6700 XT 12 GB gfx1031 + GTX 1050 Ti 4 GB vision sidecar), driven from Windows 11 3D2A over 1 GbE. Config: deck-qwen4-obliterated-t2, Strata 0.1.89, Q4_K_M trunk 19.91 GiB + Q8_0 PLE 20.27 GiB, looped T=2, int8 KV, GPU expert cache 4200/10240 slots (7087 MiB; ~59% in system RAM), MTP spec 3. Live /props ctx/thinking level: N/A to cloud arm (reference setup 64K; run notes 124K/126976).

| Metric | Local RDNA2 rig |
|---|---|
| Turns / Peak Ctx / KV Reuse % | N/A (cloud arm) |
| Prefill / Decode t/s | N/A |
| Out Tok / MTP Accept | N/A |
| Active LLM s / compactions / oc-wall | N/A |
| This draft length | ~341 words |
