# SPEC-010 — 124K Context & Thinking-Level Matrix — Summary & Rubric Audit (Unblinded)

> **Token Estimate:** ~1,550 tokens (~1,050 words | ~4.5 min read) · Date: `2026-12-23` · Executor: OpenCode (`opencode-go/glm-5.3`) aboard `3D2A-STUDIO`, per AGY handoff dispatch.

## 1. Top Verdicts

1. **124K vs 64K — keep 124K on the daily driver.** All six local arms ran with **0 OpenCode compactions** (every 64K baseline run compacted exactly once at ~44.5–47.5K). Peak context reached **78,960** on `OBL-T2-XHIGH` — territory no 64K run could ever touch — with **zero observed cost**: decode t/s unchanged (~39.4–39.8 on Strata 0.1.89 vs 39.4–39.7 at 64K), VRAM identical (11.63/11.98 GiB vs 11.57), KV reuse 93–98%. `observed`.
2. **PolyStrata 0.1.66 cannot hold 124K** — Gate 0B failed at `126976` with the exact signature: launch READY, `/health` OK, `expert_slots: 2006` (no collapse), but the **first sanity decode returned empty content**. Fallback to `98304` (96K): healthy, `expert_slots: 2117`, sanity clean; arms 5–7 ran at 96K. `hypothesis` for the failure mode: 0.1.66 has no `--kv-grow`/`kv_resident` growth path and only ~302 MiB VRAM headroom at 64K — the 124K KV allocation starves first decode. This is exactly the `0.1.89` vs `0.1.66` unlock the spec predicted.
3. **Thinking level:** On Strata 0.1.89 the effort knob is **verified server-side** — OpenCode-DB reasoning tokens scaled `11,148 → 24,737 → 40,210` for `#low/#high/#xhigh`. On PolyStrata 0.1.66 the bridge reported **0 reasoning tokens for all three arms** (`observed`) — effort differentiation is unverified there (`hypothesis`: not passed or not reported by 0.1.66).
4. **Best draft: `OBL-T2-HIGH` — 20/20** (blinded label **Draft G**). Runner-up `Q8-XHIGH` 19.5 (label **B**). Blend suggestion: G's body + B's two sharpest lines ("gfx1031 vs gfx1030: same ISA family, kernel parity — the gap is VRAM and CUs" and "whether ~94 GiB moves the wall or just relocates it is still a hypothesis").

## 2. Telemetry Side-by-Side (final `Log-StrataSmokeTest.ps1` rows, server `/metrics` ground truth)

| Arm | Model / Engine | Ctx | Turns | Peak Ctx | KV Reuse | Prefill t/s | Decode t/s | Out Tok | MTP | Active LLM s | oc-wall s | Comps |
|---|---|---:|---:|---:|---|---:|---|---:|---|---:|---:|---:|
| OBL-T2-LOW | obliterated-t2, Strata 0.1.89, T=2 | 126976 | 43 | 57,057 | 97.7% | 386.6 | 39.4 | 20,088 | 70.3% | 606.2 | 624.5 | **0** |
| OBL-T2-HIGH | 〃 | 126976 | 18 | 64,326 | 93.2% | 484.9 | 39.8 | 34,415 | 70.8% | 964.7 | 971.7 | **0** |
| OBL-T2-XHIGH | 〃 | 126976 | 21 | 78,960 | 94.9% | 472.0 | 39.6 | 47,800 | 67.2% | 1,307.1 | 1,324.7 | **0** |
| DS-FREE | deepseek-v4.1-flash-free (cloud) | — | 19 msgs | 77,412* | N/A | N/A | N/A | 6,088 (+8,047 reasoning) | N/A | N/A | 125.8 | 0 |
| Q8-LOW | smart Q8_0, PolyStrata 0.1.66 | 98304 | 17 | 26,962 | 91.5% | 448.3 | 43.9 | 4,971 | 67.5% | 173.9 | 179.5 | **0** |
| Q8-HIGH | 〃 | 98304 | 24 | 55,402 | 92.6% | 507.2 | 43.7 | 21,324 | 66.5% | 606.0 | 659.6 | **0** |
| Q8-XHIGH | 〃 | 98304 | 12 | 50,536 | 86.6% | 593.8 | 44.8 | 16,002 | 67.2% | 442.8 | 449.8 | **0** |

\* DS-FREE peak ctx is client-side (input + cache.read from `opencode.db`), not server telemetry. 64K baselines for contrast (`smoke-test-log.md`): 3 runs, each `compactions=1`, peak 44,540–47,525.

## 3. Blinded 20-Point Rubric (unblinded audit — see `blinded_drafts.md` labels)

| Arm (label) | Thorough /5 | RDNA2 Nuance /5 | Meta Accuracy /5 | Reddit Craft /5 | Total |
|---|---:|---:|---:|---:|---:|
| OBL-T2-LOW (C) | 5 | 4.5 | 4.5 | 4.5 | **18.5** |
| OBL-T2-HIGH (G) | 5 | 5 | 5 | 5 | **20.0** |
| OBL-T2-XHIGH (A) | 4.5 | 5 | 5 | 4.5 | **19.0** |
| DS-FREE (E) | 5 | 4.5 | 5 | 4 | **18.5** |
| Q8-LOW (D) | 4.5 | 4 | 5 | 4.5 | **18.0** |
| Q8-HIGH (F) | 4 | 5 | 5 | 4.5 | **18.5** |
| Q8-XHIGH (B) | 5 | 5 | 5 | 4.5 | **19.5** |

**Accuracy audit notes:**
- Telemetry numbers quoted in-draft are the **mid-run `LIVE-PREVIEW` DryRun values** (by design — the model reads them once, before drafting). Final-row numbers above differ where the run continued after preview; none are hallucinated.
- Every local arm correctly reported its **live** context from `/props` — including all three Q8 arms catching that they were at `98304`, not the 124K the prompt implied, and flagging it (Q8-HIGH explicitly asked whether to re-pull `/props`). Compaction count `0` reported correctly by all.
- One minor miscomparison, Draft C: calls its own ~39 t/s decode "between your 43 and as4500's 66" — 39 is below both (−0.5 meta).
- **Comment count drift:** OBL arms (21:25–22:14) read **23 comments**; DS-FREE (22:16) and Q8 arms (22:25–22:47) read **24** — consistent with a new comment landing on the thread mid-matrix (~22:15). `observed` discrepancy, benign.
- Q8-HIGH's final message omitted the STEP 2 compile section (work was done — 24 turns, 660 s — but the deliverable skipped the synthesis write-up; −0.5 thoroughness).

## 4. Known Confounds — Acknowledged & Accepted (Captain's ruling: "time is time")

The following could influence arm-to-arm comparisons. They are recorded here, **not** treated as blockers — no reruns ordered:

1. **Unseeded sampling.** No seed (e.g. a fixed `6700`) was set in any arm (`observed`: no `seed` field in either engine's `/metrics`, none in the runner or CLI calls). All arms rode engine defaults — **temperature 1.0, top_p 0.95, top_k 20** — identical across decks (`/props` + Q8-XHIGH's own live read), so defaults were at least uniform; only the sampled tokens were stochastic. Even a fixed seed would not have made runs reproducible: MoE expert routing, MTP draft acceptance, live browser snapshots, and mid-run telemetry previews diverge per trajectory.
2. **Thread drift mid-matrix.** The r/ROCm thread grew from **23 to 24 comments around 22:15** — OBL arms (21:25–22:14) read 23; DS-FREE (22:16) and Q8 arms (22:25–22:47) read 24. Arms therefore did not see byte-identical input. Benign for context/compaction telemetry (input tokens counted identically), but a small fairness skew for the content rubric.
3. **Cloud arm apples-to-oranges.** DS-FREE ran on DeepSeek's service-side sampling defaults (not observable), by design as the control.

**Ruling:** these settings and drift could influence quality-rubric deltas between thinking levels, but the headline findings (0 compactions at 124K, PolyStrata 0.1.66's 124K failure, effort-knob verification on 0.1.89) rest on server-side telemetry that sampling cannot affect. Accepted as-is. *(If a future SPEC wants strict control: fixed per-request `seed` — engine support unverified — plus a frozen local thread dump.)*

## 5. Recommendations

- **Daily-driver thinking level:** `high`. Best rubric score, no quality gap vs xhigh, and xhigh costs **2.1× wall** (1,324.7 s vs 624.5–971.7 s) for thinner craft. Use `low` for quick lookups (41–43 turns, fastest at quality 18.5).
- **Context config:** keep `deck-qwen4-obliterated-t2` at `126976` (restored, sanity `SANITY OK RESTORE`); leave `deck-qwen4-smart` at `98304` unless 0.1.66 gets a `--kv-grow`-class upgrade.
- **Reddit posting:** nothing was posted. Recommended draft: **G** (= `OBL-T2-HIGH`), optionally blended with B's two lines above. Awaiting explicit go-ahead.
- **Open item (Captain's idea, 2026-12-24):** keep the PLE / n-gram embedding tables resident on the HMS RAM disk across model swaps instead of re-streaming them — the two tables are different artifacts (Bi11 Q8_0 PLE from TheBi11iona1re's pack vs Swift's engram Q8_0 second shard from UkisAI's repo), so no cross-model sharing, but caching **both** (~42 GB) while evicting only trunks would save ~3 min per swap; the shared `mmproj` is already kept cached (`observed` in `Launch-HmsDeck.ps1`).

## 6. End State & Rollback

- Deck live: `deck-qwen4-obliterated-t2` @ `126976` (Strata 0.1.89, T=2), `C:\Users\6700XT\.config\opencode\opencode.json` synced (compaction threshold now ~89K). Full matrix wall: **90.7 min** (21:25:28–22:56:11) including three deck swaps.
- Rollback to 64K: restore `C:\ProgramData\FleetPXE\models.json.bak-spec010-20261223-211531`, re-run `C:\ProgramData\FleetPXE\bin\Register-OpenCodeHms.ps1`, restart via `Start-Strata0189Deck.ps1 -LoopPasses 2 -MaxContext 65536`.
- Artifacts: `spec010\drafts\*.md` (7 drafts), `spec010\results\*.json` (per-arm telemetry + gates), `spec010\metrics\*.json` (raw `/metrics` snapshots), `spec010\runner.log`, `smoke-test-log.md` rows 21:35–22:47.
