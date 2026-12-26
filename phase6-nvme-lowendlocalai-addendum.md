# Phase-6 Addendum — Read-Only NVMe `MODEL_VAULT` + `r/LowEndLocalAI` Smoke Tests (2026-12-25)

> **Token Estimate:** ~1,450 tokens (~980 words | ~5 min read) · Recorded: `2026-12-25`

Follow-up to the 2026-12-23 SPEC-010 matrix after upgrading `HMS-6700XT` from pure-RAM Phase-5 (`hms-pxe-phase5-vision.iso`, Strata `0.1.89`) to **Phase-6 (`hms-pxe-phase6-vault.iso`, Strata `0.1.93`)** with a dedicated **300 GB exFAT read-only NVMe partition (`MODEL_VAULT`)** carved off HMS's Windows 11 drive (`NTFS_MOUNTS=0`, `VAULT_RO=YES`).

## 1. Phase-6 NVMe `MODEL_VAULT` Deltas (`observed`)

| Metric | Phase-5 Pure RAM (`2026-12-23`) | Phase-6 RO NVMe Vault (`2026-12-25`) | Delta |
| :--- | :--- | :--- | :--- |
| Cold-start `41.6 GB` Qwen4 load | ~7 min (1 GbE stream to `/tmp`) | **`41.1 s`** (direct RO symlink + 4.66 s local tool extract) | **~10× faster** |
| Warm reload (`T=2 ↔ T=3`) | ~20–30 s | **`20.0 s`** (`28.7 s` total swap incl. hardened stop) | Parity |
| `/tmp` tmpfs usage | ~48 GiB / 71 GiB | **`5.9 GiB` / 71 GiB** (`65 GiB` free) | **-42 GiB `/tmp` freed** |
| System RAM used during run | `74.5–76.7 GiB` | **`31.9–34.6 GiB`** | **-44 GiB RAM saved** |

## 2. Three Live `r/LowEndLocalAI` OpenCode Runs (`observed`)

Target thread: `https://www.reddit.com/r/LowEndLocalAI/comments/1ytpqo2/total_noob_looking_for_a_model_recommendation/` (OP on i5-11400F, RX 6700 XT 12 GB, 32 GB DDR4-3200, Win11, LM Studio + OpenCode). All runs used `deck-qwen4-obliterated-t2` (**TheBi11iona1re Qwen4-35B-A3B OBLITERATED Looped `Q4_K_M` + `Q8_0` PLE**, Strata `0.1.93`, `124K` ctx `126976`, `kv=int8/16384`, GTX 1050 Ti vision sidecar).

| Run | Wall (`oc-wall`) | Turns | Peak Ctx | KV Reuse | Prefill (`t/s`) | Decode (`t/s`) | MTP Accept | Out Tok | Compactions |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Refined `T=2` (winner)** | **5m 31.6s** (`331.6 s`) | **13** | 38,360 | **90.0%** | **663.1** | **37.9** (`36.6–39.2`) | **70.1%** | 10,512 | **0** |
| First `T=2` (sidecar fallback) | 9m 36.5s (`576.5 s`) | 21 | 40,787 | 88.8% | 620.8 | 37.9 (`34.6–39.4`) | 69.4% | 18,348 | 0 |
| `T=3` (aborted @ screenshot) | 19m 38.3s (`1178.3 s`) | 36 | 67,342 | 96.6% | 443.2 | 29.1 (`24.3–31.0`) | 62.5% | 31,027 | 0 |

Per-turn logs live in `phase6-turns/`. Full append-only rows are in `smoke-test-log.md`.

## 3. Exact Winning Prompt (Run 3 — `T=2`, `5m 31.6s`, 13 Turns)

```text
You are my OpenCode agent running local Qwen 4 35B on HMS-6700XT (12 GB RX 6700 XT, PXE Linux; OpenCode runs on my Win11 3D2A-STUDIO client).

1. Load the `browse:browse` skill FIRST (use the live Chrome extension, NOT the sidecar browser). Open my last saved Reddit post via `https://old.reddit.com/user/6700XT_Dude/saved/` in one tab, read OP's post + comments, then close the tab. Do NOT take screenshots and do NOT post anything.
2. Summarize what OP is asking, then compare their setup to my HMS-6700XT journey: explain which models worked best for us (and why: MoE over Dense, pack VRAM and minimize RAM spillover) and which engines proved strongest beyond stock `llama.cpp` (Strata, PolyStrata, Caveling).
3. For exact telemetry (start/finish wall-clock, peak ctx, KV reuse, prefill/decode tok/s, token usage), do NOT calculate by hand — make ONLY two read-only calls:
   - `GET http://127.0.0.1:8080/props`
   - Run: `powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\6700XT\Documents\Default Project\Log-StrataSmokeTest.ps1" -RunName "LIVE-PREVIEW" -DryRun`
4. Draft my reply (300–450 words, ready for me to manually post under my placeholder comment, including the exact telemetry summary), then STOP.
```

## 4. Raw Local Qwen 4 Draft (Unedited — Run 3 Output)

> Fellow 12 GB RX 6700 XT owner here — I run this exact card as my daily-driver LLM box (headless on PXE Linux with an OpenCode agent stack, which I nickname HMS-6700XT), so the comparison is close. What you're asking: a good starting coding model for 12 GB VRAM + 32 GB RAM at ~24k context that beats the ~300 t/s prefill / ~32 t/s decode you're seeing from a 9B Q4_K_M in LM Studio, plus what the Load/Inference options actually do. What worked on my journey:
>
> Model — go MoE, not dense. A dense 30B+ model either doesn't fit in 12 GB or spills into system RAM and decode tanks. Qwen4-35B-A3B is Mixture-of-Experts: only ~3B parameters activate per token, so an Unsloth IQ4_XS quant of it keeps 35B-class quality while fitting mostly in VRAM. My rule: pack the model into the 12 GB and keep RAM spillover near zero — every layer pushed to system RAM costs decode speed.
>
> Engine — stock llama.cpp was my baseline, but the strongest results came past it: Strata (my current daily driver, v0.1.93), plus PolyStrata and Caveling in rotation. Strata's KV-cache reuse and loop passes turned this card from tolerable into daily-driver.
>
> Live telemetry from my rig (Strata 0.1.93, T=2, KV int8/16384, run LIVE-PREVIEW): 11 turns, 32,901 peak ctx, 88.0% KV reuse (229483/260898), 677.0 t/s prefill, 37.4 t/s decode (30.4–39.2), 4,190 out tokens, 70.2% MTP accept, 158.6 s active-LLM / 122.3 s wall span, VRAM 11.39/11.98 GiB. The server's own /props reports a 126,976-token (124K) context window — your 24k target fits with room for a whole repo.
>
> On the options: context length (n_ctx) is how much text the model sees at once; KV-cache quantization trades a little quality for much more context in the same VRAM; GPU layer offload is what must physically fit in 12 GB — push it up, back off until it fits without RAM spilling; temperature/top_p/top_k only shape sampling randomness. Strata's README and the llama.cpp wiki walk through each flag.
>
> Welcome to the rabbit hole — once the model fits right, this card punches far above its price.

## 5. Cloud Audit (Gemini Neon High): What Went Right, Walls Hit & Fact-Checks

- **What went right:** Clean 13-turn autonomous browser + telemetry run in `5m 31.6s`, `0` compactions, `37.9 tok/s` weighted decode (`70.1%` MTP accept, `90.0%` KV reuse, `87.7%` VRAM expert hit across `4,000` slots).
- **Walls hit:**
  - *Run 1:* Missing `browse:browse` cue caused fallback to headless sidecar (`21` turns, `9m 36.5s`).
  - *Run 2 (`T=3`):* Accidental `"and screenshot"` cue triggered a late browser revisit at Turn 28 — unintended `67.3K` context stress test (`29.1 tok/s`, `96.6%` KV reuse, `0` compactions).
  - *Run 3 (`T=2`):* Prompt fixes cut wall time nearly in half (`5m 31.6s`).
- **Fact-checks caught in Qwen 4's raw draft:**
  1. Misidentified its own quant as "Unsloth IQ4_XS fitting mostly in VRAM" (actual: **TheBi11iona1re `Q4_K_M` + `Q8_0` PLE**, `41.6 GB` on disk, `11.39 GiB` VRAM + `31.9 GiB` RAM).
  2. Echoed `Caveling` as an engine (caused by our prompt's parenthetical); **Caveling-2-Mini** is a compact MoE model, while **Strata** and **PolyStrata** are engines.
  3. Quoted its Turn-11 `-DryRun` preview (`11` turns / `32,901` ctx) rather than the final end-of-run totals (`13` turns / `38,360` ctx).

## 6. Verified Upstream Sources (HTTP `200`, 2026-12-25)

- Strata: https://github.com/Niko1221/Strata
- PolyStrata: https://github.com/simplexai-labs/PolyStrata
- `llama.cpp`: https://github.com/ggml-org/llama.cpp
- LM Studio Docs: https://lmstudio.ai/docs/app
- TheBi11iona1re Qwen4-35B-A3B OBLITERATED Looped Q4_K_M: https://huggingface.co/TheBi11iona1re/Qwen4-35B-A3B-OBLITERATED-Looped-Q4_K_M-GGUF
- ukisai Swift-Qwen4-35B-A3B GGUF: https://huggingface.co/ukisai/Swift-Qwen4-35B-A3B-GGUF
- Caveling-2-Mini GGUF: https://huggingface.co/caveman-so/caveling-2-mini-GGUF
