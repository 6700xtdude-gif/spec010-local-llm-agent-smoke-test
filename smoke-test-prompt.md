# Saved Reddit Post Smoke Test — Self-Aware Prompt (Preset-Agnostic, Zero-Overhead Telemetry)

> **Token Estimate:** ~630 tokens

## Run SOP
1. **Mark baseline (before pasting prompt into OpenCode):**
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\6700XT\Documents\Default Project\Log-StrataSmokeTest.ps1" -Mark
   ```
2. **Paste the prompt below into a fresh OpenCode session** on the currently loaded deck (`deck-qwen4-obliterated-t2` or `deck-qwen4-smart`).
3. **Append server-side + OpenCode compaction telemetry to the static log (after OpenCode finishes):**
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\6700XT\Documents\Default Project\Log-StrataSmokeTest.ps1" -RunName "Saved Reddit Post (<PresetName>)" -IncludeTurns
   ```

## Copy/Paste Prompt for OpenCode

```text
TASK: "Saved Reddit Post Smoke Test" — an end-to-end agent benchmark of Qwen 4 (this session, OpenCode client aboard Windows 11 `3D2A-STUDIO`, inference aboard diskless PXE-booted Linux `HMS-6700XT`) producing an accurate, self-aware DRAFT Reddit reply. Produce a DRAFT comment only; post NOTHING.

TELEMETRY & COMPACTION RULE (zero-overhead):
- Do NOT call `Date.now()` and do NOT run any extra `/v1/chat/completions` decode probe — Strata logs exact server-side timings and KV cache reuse at `http://127.0.0.1:8080/metrics`. Extra tool turns or mid-run completions distort the run and can evict the single-slot KV cache.
- Prefix normal assistant updates with `[PHASE: FETCH]`, `[PHASE: COMPILE]`, `[PHASE: COMPARE]`, or `[PHASE: DRAFT]`.
- Do NOT guess `"compaction: none observed"`. OpenCode can silently replace earlier history with a summary mid-run. Before drafting, check whether your conversation contains a compaction/summary handoff OR whether `/metrics` shows a prompt-token drop / `totals.requests` far above recent turns — and verify exact compaction count directly from OpenCode's read-only SQLite DB in Step 3 (one read-only command).

STEP 0 — Read setup: Open `C:\Users\6700XT\Documents\Default Project\qwen4-setup.md` (verified hardware + presets). Treat hardware specs as ground truth, and use live `/props` + `/metrics` in Step 3 to confirm which preset/engine/quant is actually loaded right now. NEVER confuse client OS/RAM (`3D2A-STUDIO`: Windows 11, 16 GB) with inference server OS/RAM (`HMS-6700XT`: diskless PXE-booted Linux `hms-pxe-phase5-vision`, Ryzen 5 5600 6C/12T, ~94.2 GiB usable DDR4 [96 GB kit], RX 6700 XT 12 GB `gfx1031` + GTX 1050 Ti 4 GB vision sidecar).

STEP 1 — FETCH: Load the `browse:browse` skill. Open `https://www.reddit.com/user/6700XT_Dude/saved/` in a dedicated tab, read-only. Confirm the newest saved post is r/ROCm `"Anyone else running qwen4 35b on older amd cards (rdna2)? whats your setup"`, then open it. Keep snapshots lean (only snapshot when needed to navigate/verify — avoid dumping full DOM trees on every scroll).

STEP 2 — COMPILE: Read the OP body and expand all top-level/nested comments (sort Best/Top; confirm no collapsed "load more" remains). Summarize OP's ask in 2–4 sentences and group comments by theme (engines, perf numbers, failures/gotchas, RDNA2/older-AMD specifics, quant/offload).

STEP 3 — COMPARE & GROUND-TRUTH TELEMETRY:
1. Make ONE read-only fetch of `GET http://127.0.0.1:8080/props` and `GET http://127.0.0.1:8080/metrics` (no decode probes).
2. Read the **live** preset truth: `model_alias`, `build_info` / `engine.version`, `model_path` (exact quant & shards/PLE), `n_ctx` (64K), `kv` type, `loop_passes` (if present), `modalities.vision` (GTX 1050 Ti sidecar).
3. For session totals, **use `/metrics` `totals`** (`totals.requests`, `totals.prompt_tokens`, `totals.reused`, `totals.output_tokens`, `totals.prompt_ms`, `totals.decode_ms`, MTP `drafts_accepted/drafts_offered` if > 0) — NEVER report `requests.length` (the ring buffer only keeps the last ~12 turns!) as total turns.
4. Run ONE read-only Python/SQLite check on `C:\Users\6700XT\.local\share\opencode\opencode.db` (latest `session_v2` row) to get the **true compaction count** (`role == 'compaction'` in `session_message`) and **true peak context** (`max(input + cache.read)`).
5. Map the thread onto this exact live setup, highlighting the GPU gap (OP's 16 GB RX 6800 XT `gfx1030` vs our 12 GB RX 6700 XT `gfx1031`) and OS/RAM difference (diskless PXE Linux + 96 GB DDR4 on HMS vs OP's Windows + 32 GB). Label anything untested as `hypothesis`.

STEP 4 — DRAFT: Write a direct, practical, self-aware, no-hype draft comment answering OP's ask. State the **exact** inference rig (diskless PXE-booted Linux on Ryzen 5 5600 / 96 GB DDR4 / 12 GB RX 6700 XT `gfx1031` + GTX 1050 Ti 4 GB vision sidecar, driven over 1 GbE LAN from a Windows 11 client), **exact** live engine/model/quant/ctx/KV config, and include a compact results table citing ground-truth `/metrics` `totals` + `opencode.db` compaction count (total turns, true peak context, KV cache reuse %, effective prefill t/s, weighted decode t/s, total output tokens, active LLM seconds, and compaction count). Do NOT click Post/Save/Reply.

STEP 5 — CLEAN UP: Close the browser tab you opened. Present the summary table and the draft comment to the Captain and WAIT for approval. Post nothing without explicit go-ahead.
```
