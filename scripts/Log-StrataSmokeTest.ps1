<#
.SYNOPSIS
    Zero-overhead server-side benchmark logger for Strata 0.1.89 (/metrics -> static Markdown log).
.DESCRIPTION
    Captures ground-truth token counts, KV-cache reuse, prefill/decode tok/s, MTP draft acceptance,
    and wall-clock spans directly from http://127.0.0.1:8080/metrics without adding self-timing
    tool calls or mid-run decode probes to the agent prompt.
.EXAMPLE
    # 1. Before starting the OpenCode smoke test:
    powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\6700XT\Documents\Default Project\Log-StrataSmokeTest.ps1" -Mark

    # 2. After the OpenCode smoke test finishes:
    powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\6700XT\Documents\Default Project\Log-StrataSmokeTest.ps1" -RunName "Saved Reddit Post Smoke Test" -IncludeTurns

    # Preview without modifying smoke-test-log.md:
    powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\6700XT\Documents\Default Project\Log-StrataSmokeTest.ps1" -RunName "Preview" -DryRun
#>
[CmdletBinding()]
param(
    [switch]$Mark,
    [string]$RunName = "Smoke Test",
    [string]$Notes = "",
    [string]$MetricsUrl = "http://127.0.0.1:8080/metrics",
    [string]$LogPath = "",
    [string]$BaselinePath = "",
    [switch]$IncludeTurns,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ScriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
if (-not $LogPath)      { $LogPath      = Join-Path $ScriptDir "smoke-test-log.md" }
if (-not $BaselinePath) { $BaselinePath = Join-Path $ScriptDir "smoke-test-baseline.json" }

function Get-PropOrDefault($Obj, [string]$Name, $Default = $null) {
    if ($null -eq $Obj) { return $Default }
    $prop = $Obj.PSObject.Properties[$Name]
    if ($null -eq $prop -or $null -eq $prop.Value) { return $Default }
    return $prop.Value
}

function Format-Num([double]$Val, [int]$Digits = 1) {
    return [string]::Format([System.Globalization.CultureInfo]::InvariantCulture, "{0:F$Digits}", $Val)
}

try {
    $metrics = Invoke-RestMethod -Uri $MetricsUrl -TimeoutSec 5
} catch {
    throw "Failed to reach $MetricsUrl. Verify the Strata deck and SSH tunnel (127.0.0.1:8080) are live. Error: $($_.Exception.Message)"
}

$engine  = Get-PropOrDefault $metrics "engine"
$totals  = Get-PropOrDefault $metrics "totals"
$conv    = Get-PropOrDefault $metrics "conversation_cache"
$hw      = Get-PropOrDefault $metrics "hardware"
$allReqs = @(Get-PropOrDefault $metrics "requests" @() | Sort-Object { [double](Get-PropOrDefault $_ "time" 0) })

$modelId     = [string](Get-PropOrDefault $engine "model" "unknown")
$engineVer   = [string](Get-PropOrDefault $engine "version" "unknown")
$loopPasses  = Get-PropOrDefault $engine "loop_passes" ""
$kvType      = [string](Get-PropOrDefault $engine "kv" "unknown")
$kvResident  = Get-PropOrDefault $engine "kv_resident" 0
$sinceEpoch  = [double](Get-PropOrDefault $totals "since" 0)

$lastReqId   = $null
$lastReqTime = 0.0
if ($allReqs.Count -gt 0) {
    $lastReq     = $allReqs[$allReqs.Count - 1]
    $lastReqId   = [string](Get-PropOrDefault $lastReq "id" "")
    $lastReqTime = [double](Get-PropOrDefault $lastReq "time" 0)
}

if ($Mark) {
    $baseline = [ordered]@{
        marked_local_iso  = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ssK")
        metrics_url       = $MetricsUrl
        model             = $modelId
        engine_version    = $engineVer
        loop_passes       = $loopPasses
        server_since      = $sinceEpoch
        last_request_id   = $lastReqId
        last_request_time = $lastReqTime
        totals            = [ordered]@{
            requests        = [int](Get-PropOrDefault $totals "requests" 0)
            prompt_tokens   = [int](Get-PropOrDefault $totals "prompt_tokens" 0)
            reused          = [int](Get-PropOrDefault $totals "reused" 0)
            output_tokens   = [int](Get-PropOrDefault $totals "output_tokens" 0)
            prompt_ms       = [double](Get-PropOrDefault $totals "prompt_ms" 0)
            decode_ms       = [double](Get-PropOrDefault $totals "decode_ms" 0)
            drafts_offered  = [int](Get-PropOrDefault $totals "drafts_offered" 0)
            drafts_accepted = [int](Get-PropOrDefault $totals "drafts_accepted" 0)
        }
        conv_cache        = [ordered]@{
            parks         = [int](Get-PropOrDefault $conv "parks" 0)
            restores      = [int](Get-PropOrDefault $conv "restores" 0)
            evictions     = [int](Get-PropOrDefault $conv "evictions" 0)
            refused_total = [int](Get-PropOrDefault $conv "refused_total" 0)
        }
    }

    if ($DryRun) {
        Write-Host "[DryRun] Would write baseline to $BaselinePath" -ForegroundColor Yellow
        $baseline | ConvertTo-Json -Depth 4
        return
    }

    $baseline | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $BaselinePath -Encoding UTF8
    Write-Host "[Mark] Baseline saved -> $BaselinePath" -ForegroundColor Green
    Write-Host ("       Model: {0} (Strata {1}, T={2}) | Prior requests: {3} | Last ID: {4}" -f $modelId, $engineVer, $loopPasses, $baseline.totals.requests, ($lastReqId -as [string]))
    return
}

# --- APPEND / REPORT MODE ---
$baseline = $null
$usedBaseline = $false
$scopeNote = ""

if (Test-Path -LiteralPath $BaselinePath) {
    $rawBase = Get-Content -LiteralPath $BaselinePath -Raw -Encoding UTF8 | ConvertFrom-Json
    $baseSince = [double](Get-PropOrDefault $rawBase "server_since" -1)
    if ([math]::Abs($baseSince - $sinceEpoch) -lt 2.0) {
        $baseline = $rawBase
        $usedBaseline = $true
    } else {
        $scopeNote = "Strata restarted since -Mark; logged all requests since boot"
        Write-Warning $scopeNote
    }
} else {
    $scopeNote = "No -Mark baseline; logged all requests since boot"
    Write-Warning $scopeNote
}

# Filter requests[] belonging to this run
$runReqs = @()
if ($usedBaseline) {
    $baseLastId   = [string](Get-PropOrDefault $baseline "last_request_id" "")
    $baseLastTime = [double](Get-PropOrDefault $baseline "last_request_time" 0)
    $foundIdx = -1
    if ($baseLastId) {
        for ($i = 0; $i -lt $allReqs.Count; $i++) {
            if ([string](Get-PropOrDefault $allReqs[$i] "id" "") -eq $baseLastId) {
                $foundIdx = $i
                break
            }
        }
    }
    if ($foundIdx -ge 0) {
        if ($foundIdx + 1 -lt $allReqs.Count) {
            $runReqs = @($allReqs[($foundIdx + 1)..($allReqs.Count - 1)])
        }
    } elseif ($baseLastTime -gt 0) {
        $runReqs = @($allReqs | Where-Object { [double](Get-PropOrDefault $_ "time" 0) -gt $baseLastTime })
    } else {
        $runReqs = @($allReqs)
    }
} else {
    $runReqs = @($allReqs)
}

# Calculate totals deltas (survives ring-buffer rollover)
$baseTotals = if ($usedBaseline) { Get-PropOrDefault $baseline "totals" } else { $null }
$baseConv   = if ($usedBaseline) { Get-PropOrDefault $baseline "conv_cache" } else { $null }

$deltaReqs = [int](Get-PropOrDefault $totals "requests" 0) - [int](Get-PropOrDefault $baseTotals "requests" 0)
$deltaPromptTok = [int](Get-PropOrDefault $totals "prompt_tokens" 0) - [int](Get-PropOrDefault $baseTotals "prompt_tokens" 0)
$deltaReusedTok = [int](Get-PropOrDefault $totals "reused" 0) - [int](Get-PropOrDefault $baseTotals "reused" 0)
$deltaOutTok    = [int](Get-PropOrDefault $totals "output_tokens" 0) - [int](Get-PropOrDefault $baseTotals "output_tokens" 0)
$deltaPromptMs  = [double](Get-PropOrDefault $totals "prompt_ms" 0) - [double](Get-PropOrDefault $baseTotals "prompt_ms" 0)
$deltaDecodeMs  = [double](Get-PropOrDefault $totals "decode_ms" 0) - [double](Get-PropOrDefault $baseTotals "decode_ms" 0)
$deltaOffered   = [int](Get-PropOrDefault $totals "drafts_offered" 0) - [int](Get-PropOrDefault $baseTotals "drafts_offered" 0)
$deltaAccepted  = [int](Get-PropOrDefault $totals "drafts_accepted" 0) - [int](Get-PropOrDefault $baseTotals "drafts_accepted" 0)

$deltaParks     = [int](Get-PropOrDefault $conv "parks" 0) - [int](Get-PropOrDefault $baseConv "parks" 0)
$deltaRestores  = [int](Get-PropOrDefault $conv "restores" 0) - [int](Get-PropOrDefault $baseConv "restores" 0)
$deltaEvictions = [int](Get-PropOrDefault $conv "evictions" 0) - [int](Get-PropOrDefault $baseConv "evictions" 0)

if ($deltaReqs -le 0 -and $runReqs.Count -eq 0) {
    Write-Warning "No new requests recorded since baseline. Run the smoke test first (or pass -Mark before starting)."
    return
}

# Per-turn stats from requests[]
$peakCtx      = 0
$activeLlmS   = 0.0
$ttftSum      = 0.0
$ttftCount    = 0
$hitSum       = 0.0
$hitCount     = 0
$minDecode    = [double]::PositiveInfinity
$maxDecode    = 0.0
$firstStart   = [double]::PositiveInfinity
$lastEnd      = 0.0

foreach ($r in $runReqs) {
    $pt = [int](Get-PropOrDefault $r "prompt_tokens" 0)
    if ($pt -gt $peakCtx) { $peakCtx = $pt }

    $dur = [double](Get-PropOrDefault $r "duration_s" 0)
    $activeLlmS += $dur

    $tEnd = [double](Get-PropOrDefault $r "time" 0)
    if ($tEnd -gt 0) {
        $tStart = $tEnd - $dur
        if ($tStart -lt $firstStart) { $firstStart = $tStart }
        if ($tEnd -gt $lastEnd) { $lastEnd = $tEnd }
    }

    $ttft = Get-PropOrDefault $r "first_engine_token_s" $null
    if ($null -ne $ttft) { $ttftSum += [double]$ttft; $ttftCount++ }

    $hr = Get-PropOrDefault $r "hit_rate" $null
    if ($null -ne $hr) { $hitSum += [double]$hr; $hitCount++ }

    $dt = Get-PropOrDefault $r "decode_tok_s" $null
    if ($null -ne $dt -and [double]$dt -gt 0) {
        if ([double]$dt -lt $minDecode) { $minDecode = [double]$dt }
        if ([double]$dt -gt $maxDecode) { $maxDecode = [double]$dt }
    }
}

$wallSpanS    = if ($lastEnd -gt $firstStart) { $lastEnd - $firstStart } else { $activeLlmS }
if ($deltaReqs -gt $runReqs.Count -and ($deltaPromptMs + $deltaDecodeMs) -gt 0) {
    $activeLlmS = ($deltaPromptMs + $deltaDecodeMs) / 1000.0
}
$newPromptTok = [math]::Max(0, $deltaPromptTok - $deltaReusedTok)
$kvReusePct   = if ($deltaPromptTok -gt 0) { ($deltaReusedTok / [double]$deltaPromptTok) * 100.0 } else { 0.0 }
$prefillTps   = if ($deltaPromptMs -gt 0) { $newPromptTok / ($deltaPromptMs / 1000.0) } else { 0.0 }
$decodeTps    = if ($deltaDecodeMs -gt 0) { $deltaOutTok / ($deltaDecodeMs / 1000.0) } else { 0.0 }
$mtpAccPct    = if ($deltaOffered -gt 0) { ($deltaAccepted / [double]$deltaOffered) * 100.0 } else { 0.0 }
$meanTtftS    = if ($ttftCount -gt 0) { $ttftSum / $ttftCount } else { 0.0 }
$meanHitPct   = if ($hitCount -gt 0) { ($hitSum / $hitCount) * 100.0 } else { 0.0 }

$vramUsedGiB  = ([double](Get-PropOrDefault $hw "gpu_mem_used" 0)) / 1GB
$vramTotGiB   = ([double](Get-PropOrDefault $hw "gpu_mem_total" 0)) / 1GB
$ramUsedGiB   = ([double](Get-PropOrDefault $hw "ram_used" 0)) / 1GB

$noteParts = @()
if ($Notes) { $noteParts += $Notes }
if ($scopeNote) { $noteParts += $scopeNote }
if ($deltaReqs -gt $runReqs.Count) {
    $noteParts += ("ring-trimmed ({0}/{1} turns kept)" -f $runReqs.Count, $deltaReqs)
}
if ($deltaParks -gt 0 -or $deltaEvictions -gt 0) {
    $noteParts += ("cache parks={0} restores={1} evict={2}" -f $deltaParks, $deltaRestores, $deltaEvictions)
}
$noteParts += ("VRAM {0}/{1} GiB, RAM {2} GiB, exp-hit {3}%" -f (Format-Num $vramUsedGiB 2), (Format-Num $vramTotGiB 2), (Format-Num $ramUsedGiB 1), (Format-Num $meanHitPct 1))

# Check OpenCode SQLite DB (read-only) for ground-truth compaction count & true session peak context
$ocDb = Join-Path $env:USERPROFILE ".local\share\opencode\opencode.db"
if (Test-Path -LiteralPath $ocDb) {
    try {
        $ocPy = @"
import json, sqlite3, sys
db = sqlite3.connect('file:' + sys.argv[1].replace('\\\\','/') + '?mode=ro', uri=True)
cur = db.cursor()
row = cur.execute("SELECT id, title, time_created, time_updated FROM session_v2 ORDER BY time_updated DESC LIMIT 1").fetchone()
if row:
    sid, title, tc, tu = row
    msgs = cur.execute("SELECT type, data FROM session_message WHERE session_id=?", (sid,)).fetchall()
    comps = 0
    max_ctx = 0
    for mt, raw in msgs:
        d = json.loads(raw) if raw else {}
        if d.get("role") == "compaction" or mt == "compaction":
            comps += 1
        tok = d.get("tokens") or {}
        if isinstance(tok, dict):
            c = int(tok.get("input", 0) or 0) + int((tok.get("cache") or {}).get("read", 0) or 0)
            if c > max_ctx: max_ctx = c
    print(json.dumps({"sid": sid, "compactions": comps, "oc_peak_ctx": max_ctx, "wall_s": round((tu - tc)/1000.0, 1)}))
"@
        $ocJson = $ocPy | & python - $ocDb 2>$null
        if ($ocJson) {
            $ocInfo = $ocJson | ConvertFrom-Json
            if ([int]$ocInfo.oc_peak_ctx -gt $peakCtx) { $peakCtx = [int]$ocInfo.oc_peak_ctx }
            $noteParts += ("opencode compactions={0}, oc-wall={1}s" -f $ocInfo.compactions, $ocInfo.wall_s)
        }
    } catch { }
}
$finalNotes = ($noteParts -join "; ") -replace "\|", "/"

$stamp      = (Get-Date).ToString("yyyy-MM-dd HH:mm")
$safeName   = $RunName -replace "\|", "/"
$modelCell  = "{0} (Strata {1}, T={2}, kv={3}/{4})" -f $modelId, $engineVer, $loopPasses, $kvType, $kvResident
$kvCell     = "{0}% ({1}/{2})" -f (Format-Num $kvReusePct 1), $deltaReusedTok, $deltaPromptTok
$decodeCell = if ($minDecode -lt [double]::PositiveInfinity -and $runReqs.Count -gt 1) {
    "{0} ({1}-{2})" -f (Format-Num $decodeTps 1), (Format-Num $minDecode 1), (Format-Num $maxDecode 1)
} else {
    Format-Num $decodeTps 1
}
$mtpCell    = if ($deltaOffered -gt 0) { "{0}% ({1}/{2})" -f (Format-Num $mtpAccPct 1), $deltaAccepted, $deltaOffered } else { "n/a" }

$row = "| {0} | {1} | {2} | {3} | {4} | {5} | {6} | {7} | {8} | {9} | {10} | {11} | {12} |" -f `
    $stamp, $safeName, $modelCell, $deltaReqs, $peakCtx, $kvCell, `
    (Format-Num $prefillTps 1), $decodeCell, $deltaOutTok, $mtpCell, `
    (Format-Num $activeLlmS 1), (Format-Num $wallSpanS 1), $finalNotes

if (-not $DryRun) {
    if (-not (Test-Path -LiteralPath $LogPath)) {
        $header = @(
            "# Strata Smoke Test Log (Server-Side /metrics)"
            ""
            "> **Token Estimate:** ~180 tokens (header; grows ~45 tokens per appended run)"
            ""
            "Append-only log generated by ``Log-StrataSmokeTest.ps1`` from ``http://127.0.0.1:8080/metrics`` (ground-truth server telemetry; zero prompt-side timing overhead)."
            ""
            "| Date (Local) | Run | Model / Engine | Turns | Peak Ctx | KV Reuse (reused/prompt) | Prefill t/s | Decode t/s (min-max) | Out Tok | MTP Accept | Active LLM s | Wall Span s | Telemetry Notes |"
            "| --- | --- | --- | ---: | ---: | --- | ---: | --- | ---: | --- | ---: | ---: | --- |"
        )
        $header -join "`r`n" | Set-Content -LiteralPath $LogPath -Encoding UTF8
    }
    Add-Content -LiteralPath $LogPath -Value $row -Encoding UTF8
    Write-Host "[Logged] Appended 1 run -> $LogPath" -ForegroundColor Green
} else {
    Write-Host "[DryRun] Would append row to $LogPath" -ForegroundColor Yellow
}

if ($IncludeTurns -and $runReqs.Count -gt 0) {
    $turnFile = Join-Path (Split-Path -Parent $LogPath) ("smoke-test-turns-{0}.md" -f (Get-Date).ToString("yyyyMMdd-HHmmss"))
    $turnLines = @(
        ("# Per-Turn Breakdown — {0} ({1})" -f $safeName, $stamp)
        ""
        ("> **Token Estimate:** ~{0} tokens" -f (120 + ($runReqs.Count * 28)))
        ""
        ("Model: ``{0}`` | Engine: ``Strata {1}`` | Mean TTFT: ``{2} s`` | KV Reuse: ``{3}``" -f $modelId, $engineVer, (Format-Num $meanTtftS 2), $kvCell)
        ""
        "| # | Req ID | Prompt | Reused | New Prefill | Out Tok | Prefill ms | Decode ms | Decode t/s | TTFT s | Dur s | Exp Hit % | MTP (acc/off) | Finish |"
        "| ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- | --- |"
    )
    $idx = 0
    foreach ($r in $runReqs) {
        $idx++
        $pt  = [int](Get-PropOrDefault $r "prompt_tokens" 0)
        $ru  = [int](Get-PropOrDefault $r "reused" 0)
        $pr  = Get-PropOrDefault $r "prompt_read" $null
        $np  = if ($null -ne $pr) { [int]$pr } else { [math]::Max(0, $pt - $ru) }
        $ot  = [int](Get-PropOrDefault $r "output_tokens" 0)
        $pm  = [double](Get-PropOrDefault $r "prompt_ms" 0)
        $dm  = [double](Get-PropOrDefault $r "decode_ms" 0)
        $dt  = [double](Get-PropOrDefault $r "decode_tok_s" 0)
        $tt  = [double](Get-PropOrDefault $r "first_engine_token_s" 0)
        $du  = [double](Get-PropOrDefault $r "duration_s" 0)
        $hr  = [double](Get-PropOrDefault $r "hit_rate" 0) * 100.0
        $da  = [int](Get-PropOrDefault $r "drafts_accepted" 0)
        $do  = [int](Get-PropOrDefault $r "drafts_offered" 0)
        $fin = [string](Get-PropOrDefault $r "finish" "")
        $rid = [string](Get-PropOrDefault $r "id" "")

        $turnLines += ("| {0} | ``{1}`` | {2} | {3} | {4} | {5} | {6} | {7} | {8} | {9} | {10} | {11}% | {12}/{13} | {14} |" -f `
            $idx, $rid, $pt, $ru, $np, $ot, (Format-Num $pm 1), (Format-Num $dm 1), (Format-Num $dt 1), `
            (Format-Num $tt 2), (Format-Num $du 2), (Format-Num $hr 1), $da, $do, $fin)
    }
    if (-not $DryRun) {
        $turnLines -join "`r`n" | Set-Content -LiteralPath $turnFile -Encoding UTF8
        Write-Host "[Logged] Per-turn table -> $turnFile" -ForegroundColor Green
    } else {
        Write-Host "[DryRun] Per-turn table preview ($($runReqs.Count) turns):" -ForegroundColor Yellow
        $turnLines -join "`r`n"
    }
}

Write-Host "`n--- Copy-Ready Summary Row ---" -ForegroundColor Cyan
Write-Host $row
