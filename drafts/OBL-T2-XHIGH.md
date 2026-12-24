# SPEC-010 Draft — Arm `OBL-T2-XHIGH`

> Extracted 2026-12-23 22:14 from session `ses_d59d26e9cffeCT3bb4NkX5fYic` (model `{"id":"deck-qwen4-obliterated-t2","providerID":"hms-pxe","variant":"xhigh"}`, directory `C:/Users/6700XT/Documents/Default Project`)
>
> wall_s=1324.7 | messages=22 | compactions=0 | peak_ctx=78960 | tokens in/out/reasoning=47281/7590/40210

---

Column headers resolved. The live row maps cleanly:
- **Active LLM s = 730.8** (col 11), **Wall Span s = 554.6** (col 12), and the Telemetry Notes carry **opencode compactions=0** and **oc-wall=627.4s**.

Browser tab closed (`[1983030065]`). All five steps are complete. Here's the deliverable.

---

## [PHASE: DRAFT] SPEC-010 results — arm `OBL-T2-XHIGH`

**OP's ask (2–4 sentences):** Difficult‑Spray‑6126 runs Qwen4‑35B‑A3B (UD‑Q4_K_XL) on a single RX 6800 XT (16 GB `gfx1030`) + 32 GB RAM, Windows + ROCm, own llama.cpp build — ~43 t/s on an agent loop at 64k context. Having seen far higher numbers on 6800/6900 XT via Strata + Linux (usually 60–128 GB RAM), they want card/RAM/OS, engine, and long‑context t/s, to settle whether "Windows + 32 GB" is the ceiling or a missing lever.

**Thread themes (all 23 comments, Best‑ordered, `moreCount:0`):** engines/forks (radiance, NoTensorStrata, PolyStrata‑RDNA2, project‑maya, jstamagal/Strata‑gfx1030, hix2); 6800M `gfx1031` + IQ3_XXS/DDR4 offload (as4500, Outside_Barracuda599); 6900 XT (CryptoStef33: 90 t/s avg @ 270k, 64 GB); dual 6800 XT row‑split vs layer‑split (Agreeable_Hat_7189: tensor‑parallel 0.5/0.5, row ≫ layer); DDR4‑bandwidth consensus.

### Summary table (logger numbers verbatim, `-DryRun` preview)

| Field | Value |
|---|---|
| Rig | `deck-qwen4-obliterated-t2` · Strata 0.1.89 · T=2 · kv=int8/16384 |
| Live ctx (`/props`) | **126976** (124K) · vision ON (1050 Ti) · slots 1 |
| Turns / Peak Ctx | 17 / 60000 |
| KV Reuse | 93.9% (609163/648444) |
| Prefill / Decode t/s | 484.2 / 39.2 (37.8‑41.1) |
| Out Tok / MTP Accept | 25489 / 66.7% (12952/19431) |
| Active LLM s / Wall Span s | 730.8 / 554.6 |
| **opencode compactions** | **0** · oc-wall=627.4s |
| VRAM / RAM / exp-hit | 11.63/11.98 GiB · 75.9 GiB · 92.3% |

### Final draft comment (Reddit‑ready, ~330 words | ~2 min read) — **DRAFT ONLY, nothing posted**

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

**Telemetry compliance:** exactly two read-only calls (GET `/props` + one `-DryRun` logger preview); no SQLite, no raw `/metrics` math, no self-timed decode probes. **Nothing posted** — no Post/Save/Reply clicked. Browser tab closed.

Standing by for your approval, Capt'n. Want me to (a) leave it as-is, (b) tighten/expand the draft, or (c) adjust the table? Write-in always welcome.
