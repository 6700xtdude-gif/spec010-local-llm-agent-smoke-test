# SPEC-010 — 124K Context & Thinking-Level Meta Smoke Test Matrix (Autonomous GLM 5.3 Execution Plan)

> **Token Estimate:** ~1,650 tokens (~1,150 words | ~4.5 min read) · Date: `2026-12-23` · Author: AGY (Chief Steward) → Executor: OpenCode (`opencode-go/glm-5.3`)

## 1. Objective
Run an automated, apples-to-apples **124K-context (`126976`)** extension of the **"Saved Reddit Post Meta Smoke Test"** across:
1. Both local HMS-6700XT Qwen 4 decks (`deck-qwen4-obliterated-t2` @ Strata `0.1.89` and `deck-qwen4-smart` @ PolyStrata `0.1.66`),
2. Multiple **thinking/reasoning levels** (`low`, `high`, `xhigh`) per local model, and
3. Cloud control arm **`opencode/deepseek-v4.1-flash-free`** (with an optional deferred Antigravity / Neon 2 browser arm once AGY tokens refresh).

Goal: eliminate the ~45K–47.5K mid-run compaction seen in all three 64K runs (`observed` in `smoke-test-log.md`), measure exact server-side speed/KV/VRAM scaling at 124K, and **evaluate content quality, thread thoroughness, RDNA2 technical nuance, and meta self-awareness** on a blinded 20-point rubric so Captain Buttons can pick the strongest draft (or blend the best points) to post to r/ROCm.

---

## 2. Verified 64K Baseline Already Collected (`observed`, 2026-12-23)
Source: `C:\Users\6700XT\Documents\Default Project\smoke-test-log.md`

| Run | Model / Engine (64K, `high`) | Turns | Peak Ctx | Compactions | KV Reuse | Prefill t/s | Decode t/s | Out Tok | OpenCode Wall | Exp Hit |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 (v1 prompt) | `deck-qwen4-obliterated-t2` (Strata `0.1.89`, `T=2`) | 37 | 46,829 | 1 | 95.5% | 414.9 | 39.4 | 27,524 | 855.2 s | 88.8% |
| 2 (self-aware) | `deck-qwen4-smart` (PolyStrata `0.1.66`, Q8_0) | 25 | 47,525 | 1 | 87.5% | 567.3 | 45.0 | 35,522 | 1,024.1 s | 71.7% |
| 3 (self-aware) | `deck-qwen4-obliterated-t2` (Strata `0.1.89`, `T=2`) | 26 | 44,540 | 1 | 94.1% | 431.5 | 39.7 | 23,244 | 732.4 s | 88.2% |

**Two lessons locked in from Runs 1–3 (`observed`):**
1. **Why 64K always compacted:** OpenCode auto-compacts around ~70–75% of `opencode.json` `limit.context` (~45–47.5K on 64K). Moving BOTH HMS and `opencode.json` to **`126976` (~124K)** pushes auto-compaction past ~89K — expected **0 compactions** (`hypothesis`, verify in Gate 0 & matrix).
2. **Never make the tested model do raw `/metrics` JSON math:** Run 3 still mistook `requests.length` (12-item ring buffer) for total turns and divided total prompt tokens by `prompt_ms` (`~7,000 t/s` instead of `431.5 t/s`). Fix: run `Log-StrataSmokeTest.ps1 -DryRun` (one read-only call!) inside Step 3 so the model reads pre-computed, verified numbers directly.

---

## 3. Verified Automation Primitives (`observed`)
- **Headless OpenCode CLI:** `C:\Users\6700XT\AppData\Local\Programs\ai.opencode.desktop\opencode-cli.exe`
- **Thinking-level selector:** `--model provider/model#variant` (`low`, `high`, `xhigh`) + `--auto` + `--title "SPEC-010 ..."` + `--archived` (optional) + `--format json` (optional).
- **Exact model IDs (`observed` via `opencode-cli.exe models`):**
  - `hms-pxe/deck-qwen4-obliterated-t2#low` | `#high` | `#xhigh`
  - `hms-pxe/deck-qwen4-smart#low` | `#high` | `#xhigh`
  - `opencode/deepseek-v4.1-flash-free` (cloud free control; check `#low`/`#high` support or run default)
- **Deck switcher & config sync:**
  - `C:\ProgramData\FleetPXE\models.json` → set `"context": 126976` (backup first!)
  - `C:\ProgramData\FleetPXE\bin\Register-OpenCodeHms.ps1` → propagates `126976` into `C:\Users\6700XT\.config\opencode\opencode.json` (**critical**: without this, OpenCode still compacts at ~45K!)
  - `C:\ProgramData\FleetPXE\bin\Launch-HmsDeck.ps1 -Preset <id> -NoHud` (already fixed for hashtable splatting + pre-clean `strata-poly` stop + auto `mmproj` staging).
  - **SSH tunnel note:** If `Launch-HmsDeck.ps1` runs from a subshell that reaps child processes on exit, verify `http://127.0.0.1:8080/health` and, if closed, spawn a detached tunnel via `Win32_Process.Create` (`ssh.exe -N -o BatchMode=yes ... -L 127.0.0.1:8080:127.0.0.1:8080 hms-pxe`).
- **Telemetry logger:** `C:\Users\6700XT\Documents\Default Project\Log-StrataSmokeTest.ps1` (`-Mark` before each arm; `-RunName "..." -IncludeTurns` after each arm; reads `/metrics` + `opencode.db` compactions + peak ctx).

---

## 4. Test Matrix (Order Minimizes 1 GbE Swaps!)

Run all arms for the **currently loaded deck first** (`deck-qwen4-obliterated-t2` is ALREADY loaded on HMS right now!) so only **ONE** 9-minute Q8_0 swap is needed for the entire matrix:

| Order | Arm ID | Model + Thinking Variant | Context | Deck Swap? |
| ---: | --- | --- | ---: | --- |
| **G0-A** | Gate 0A | `deck-qwen4-obliterated-t2` restart at `126976` ctx + 1-turn sanity | 124K (`126976`) | Restart only (~18 s) |
| **1** | `OBL-T2-LOW` | `hms-pxe/deck-qwen4-obliterated-t2#low` | 124K | None |
| **2** | `OBL-T2-HIGH` | `hms-pxe/deck-qwen4-obliterated-t2#high` | 124K | None |
| **3** | `OBL-T2-XHIGH` | `hms-pxe/deck-qwen4-obliterated-t2#xhigh` | 124K | None |
| **4** | `DS-FREE` | `opencode/deepseek-v4.1-flash-free` | Cloud default | None (runs anytime) |
| **G0-B** | Gate 0B | Swap HMS to `deck-qwen4-smart` at `126976` ctx + 1-turn sanity | 124K (`126976`) | 1 swap (~9 min) |
| **5** | `Q8-LOW` | `hms-pxe/deck-qwen4-smart#low` | 124K | None |
| **6** | `Q8-HIGH` | `hms-pxe/deck-qwen4-smart#high` | 124K | None |
| **7** | `Q8-XHIGH` | `hms-pxe/deck-qwen4-smart#xhigh` | 124K | None |
| **Post** | Restore | Restore daily driver `deck-qwen4-obliterated-t2` (at `126976` if Gate 0A passed cleanly, else `65536`) | Daily driver | 1 swap (~8 min) |

**Gate 0B Fallback Rule (`deck-qwen4-smart` PolyStrata `0.1.66` at 124K):**
`PolyStrata 0.1.66` had only `302 MiB` free VRAM at 64K (`observed`). If `126976` fails to boot, OOMs, or drops `expert_slots` below `1000` (catastrophic decode collapse), record the exact failure in the report (`observed`), test `98304` (~96K) as fallback, and if still unsafe, run Arms 5–7 at `65536` and log why `0.1.89`'s `--kv-grow` / `kv_resident: 16384` unlocks 124K where `0.1.66` cannot!

**Optional Arm 8 (Antigravity / Neon 2 — Deferred):**
Antigravity has a built-in `browser` subagent that can navigate to `https://www.reddit.com/user/6700XT_Dude/saved/` (pausing once for Captain to sign into Reddit in the browser pane if not authenticated). Defer Arm 8 until AGY token quota resets, or feed it the frozen thread dump if desired.

---

## 5. Prompt Upgrade for SPEC-010 (Meta Angle + Nuance + Zero Math Errors)
Create `C:\Users\6700XT\Documents\Default Project\smoke-test-prompt-spec010.md` based on `smoke-test-prompt.md`, with **three surgical upgrades**:
1. **Lean on pre-computed telemetry in Step 3:** Instruct local arms to run ONE read-only command:
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\6700XT\Documents\Default Project\Log-StrataSmokeTest.ps1" -RunName "LIVE-PREVIEW" -DryRun
   ```
   This prints exact pre-computed `Turns`, `Peak Ctx`, `KV Reuse %`, `Prefill t/s`, `Decode t/s`, `Out Tok`, `MTP Accept`, `Active LLM s`, and `opencode compactions` — eliminating ring-buffer & prefill math errors permanently! (For `DS-FREE`, skip local `/metrics` and note cloud-arm latency/tokens from OpenCode only.)
2. **Embrace the "Meta" angle explicitly in Step 4:** Frame the Reddit reply around the live meta experiment — *"This reply was researched, expanded across all 23 comments, timed via server `/metrics`, and drafted autonomously by the exact local Qwen 4 rig being benchmarked"* (and for `DS-FREE`, explicitly identify as the cloud control arm comparing against Captain's local RDNA2 rig).
3. **Elevate RDNA2 technical depth & nuance:** Require the draft to engage thoughtfully with the thread's real RDNA2 constraints (12–16 GB VRAM ceiling vs 35B MoE footprint, DDR4 offload bandwidth wall, lack of WMMA/FP8 on Navi 21/22, `gfx1031` vs `gfx1030` parity, engine levers like `int8` KV + `--kv-grow` + expert caching + MTP + `T=2` loop vs raw quant shrinkage, and time-to-task-quality over raw tok/s) — zero hype, zero AI filler, Reddit-ready formatting (bulleted metrics or clean markdown table, post NOTHING).

---

## 6. Blinded Content & Nuance Rubric (20 Points — Scored by GLM 5.3 + Blinded Packet for Captain)
For every completed arm, extract the final assistant draft from `opencode.db` into `C:\Users\6700XT\Documents\Default Project\spec010\drafts\<ARM_ID>.md` AND build a **blinded review pack** (`spec010\blinded_drafts.md` + `blinding_key.json`, random labels `Draft A..G`, stripping model/thinking tags where helpful for content review while keeping a separate unblinded accuracy audit):

1. **Thread Thoroughness (0–5):** Accurately synthesizes OP's ask + key community findings (engines/forks, 6800M `gfx1031` IQ3_XXS, 6900 XT, dual 6800 XT row-split vs layer-split, DDR4 offload consensus).
2. **RDNA2 Nuance & Insight (0–5):** Original, grounded engineering perspective on collective RDNA2 woes (VRAM vs DDR4 wall, quant quality vs speed, engine-level mitigations, Windows vs PXE Linux tradeoffs) — adds value beyond echoing the thread.
3. **Meta Self-Awareness & Factual Accuracy (0–5):** Nails the meta framing, exact rig truth (PXE diskless Linux, Ryzen 5 5600, ~94.2 GiB DDR4, RX 6700 XT 12 GB `gfx1031` + GTX 1050 Ti 4 GB vision, Windows 11 client), exact live engine/quant/ctx/thinking config, and 100% accurate telemetry + compaction count (deduct -2 per hallucinated hardware/telemetry claim).
4. **Reddit Craft & Post-Readiness (0–5):** Crisp, human, no-hype tone, tight length (~200–350 words), zero forbidden hype/slop, ready to paste onto r/ROCm.

---

## 7. Automated Runner Architecture (For OpenCode GLM 5.3 to Build & Run)
Build `C:\Users\6700XT\Documents\Default Project\spec010\Run-Spec010Matrix.ps1` (non-admin PowerShell 5.1):
- **Safety:** Never clicks Post/Reply; hard 25-minute per-arm timeout; aborts arm cleanly on error and moves to next arm without corrupting prior logs.
- **Per-Arm Loop:**
  1. Confirm `http://127.0.0.1:8080/health` (for local arms) + verify browser MCP is clean (no stray Reddit tabs).
  2. Run `Log-StrataSmokeTest.ps1 -Mark` (local arms).
  3. Launch `opencode-cli.exe run -m <model#variant> --auto --title "SPEC-010 <ARM_ID>" -f "C:\Users\6700XT\Documents\Default Project\smoke-test-prompt-spec010.md" "Execute the attached SPEC-010 smoke test prompt verbatim. Post nothing."`
  4. Immediately run `Log-StrataSmokeTest.ps1 -RunName "SPEC-010 <ARM_ID>" -IncludeTurns` (local arms) + dump exact session transcript & draft from `opencode.db` into `spec010\drafts\<ARM_ID>.md` + JSON telemetry into `spec010\results.json`.
- **Deliverables on Completion:**
  - `C:\Users\6700XT\Documents\Default Project\spec010\summary.md` (side-by-side telemetry table + 20-point rubric scores + recommendation for daily-driver thinking level & 124K vs 64K verdict)
  - `C:\Users\6700XT\Documents\Default Project\spec010\blinded_drafts.md` + `blinding_key.json`
  - Agent-Bridge reply dispatch back to Captain & AGY!

## 8. Rollback
- Restore `C:\ProgramData\FleetPXE\models.json` backup (`context: 65536`), run `C:\ProgramData\FleetPXE\bin\Register-OpenCodeHms.ps1`, and restart `Start-Strata0189Deck.ps1 -LoopPasses 2 -MaxContext 65536`.
