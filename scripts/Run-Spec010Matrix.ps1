<#
.SYNOPSIS
    SPEC-010 autonomous matrix runner (non-admin PowerShell 5.1).
    Runs the 124K blinded smoke-test arms end-to-end per SPEC-010:
      Arms 1-3: hms-pxe/deck-qwen4-obliterated-t2 #low/#high/#xhigh (deck already live at 126976)
      Arm 4:    opencode/deepseek-v4.1-flash-free (cloud control)
      Gate 0B:  swap HMS to deck-qwen4-smart (fallback ladder 126976 -> 98304 -> 65536)
      Arms 5-7: hms-pxe/deck-qwen4-smart #low/#high/#xhigh
      Post:     restore daily driver deck-qwen4-obliterated-t2 + re-sync opencode.json
    Safety: never clicks Post/Reply (prompt forbids it), hard 25-min per-arm timeout,
    kills the arm process tree on timeout and moves on. Results accumulate in
    spec010\results\<ARM>.json so the runner is resumable (skips completed arms).
.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\6700XT\Documents\Default Project\spec010\Run-Spec010Matrix.ps1"
#>
[CmdletBinding()]
param(
    [switch]$Force   # re-run arms even if spec010\results\<ARM>.json exists
)

$ErrorActionPreference = 'Continue'

$Proj      = 'C:\Users\6700XT\Documents\Default Project'
$Spec      = Join-Path $Proj 'spec010'
$Drafts    = Join-Path $Spec 'drafts'
$Results   = Join-Path $Spec 'results'
$LogsDir   = Join-Path $Spec 'logs'
$TransDir  = Join-Path $Spec 'transcripts'
$MetricsD  = Join-Path $Spec 'metrics'
$PromptF   = Join-Path $Proj 'smoke-test-prompt-spec010.md'
$Logger    = Join-Path $Proj 'Log-StrataSmokeTest.ps1'
$Cli       = 'C:\Users\6700XT\AppData\Local\Programs\ai.opencode.desktop\opencode-cli.exe'
$FleetBin  = 'C:\ProgramData\FleetPXE\bin'
$ModelsJson= 'C:\ProgramData\FleetPXE\models.json'
$RunnerLog = Join-Path $Spec 'runner.log'

foreach ($d in @($Spec, $Drafts, $Results, $LogsDir, $TransDir, $MetricsD)) {
    if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
}

function Log([string]$Msg) {
    $line = "[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Msg
    Add-Content -LiteralPath $RunnerLog -Value $line -Encoding UTF8
    Write-Host $line -ForegroundColor Cyan
}

function Flatten([string]$S) {
    if ($null -eq $S) { return '' }
    return (@($S -split '\r?\n' | Where-Object { "$_".Trim() }) -join ' | ')
}

function Get-DeckHealth {
    try { return Invoke-RestMethod -Uri 'http://127.0.0.1:8080/health' -TimeoutSec 5 } catch { return $null }
}

function Invoke-DeckSanity([string]$Tag) {
    try {
        $h = Get-DeckHealth
        $body = @{
            model = $h.model
            messages = @(@{ role = 'user'; content = "Reply with exactly: SANITY OK $Tag" })
            max_tokens = 48; stream = $false
        } | ConvertTo-Json -Depth 4
        $r = Invoke-RestMethod -Uri 'http://127.0.0.1:8080/v1/chat/completions' -Method Post -Body $body -ContentType 'application/json' -TimeoutSec 120
        return $r.choices[0].message.content
    } catch { return "SANITY FAIL: $($_.Exception.Message)" }
}

function Save-MetricsSnapshot([string]$Name) {
    try {
        $m = Invoke-RestMethod -Uri 'http://127.0.0.1:8080/metrics' -TimeoutSec 10
        $m | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath (Join-Path $MetricsD "$Name.json") -Encoding UTF8
        return $true
    } catch { Log "metrics snapshot '$Name' FAILED: $($_.Exception.Message)"; return $false }
}

function Save-Result([string]$Name, [object]$Rec) {
    $Rec | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $Results "$Name.json") -Encoding UTF8
}

function Test-ArmDone([string]$Id) {
    (-not $Force) -and (Test-Path -LiteralPath (Join-Path $Results "$Id.json"))
}

function Invoke-Arm([string]$Id, [string]$Model, [bool]$Local, [int]$TimeoutSec = 1500) {
    if (Test-ArmDone $Id) { Log "ARM $Id skipped (result exists)"; return }
    Log "=== ARM $Id ($Model) START ==="
    $rec = [ordered]@{
        arm = $Id; model = $Model; local = $Local
        started = (Get-Date).ToString('o')
        status = 'unknown'; wall_s = 0
        deck_model = $null; deck_ctx = $null
        log_row = $null; draft = $null
    }
    try {
        if ($Local) {
            $h = Get-DeckHealth
            if (-not $h -or -not $h.loaded) { Log "ARM $Id ABORT: deck unhealthy"; $rec.status = 'deck-unhealthy'; Save-Result $Id $rec; return }
            $rec.deck_model = $h.model; $rec.deck_ctx = $h.max_context
            Log "ARM $Id deck: $($h.model) ctx=$($h.max_context)"
            $san = Invoke-DeckSanity $Id
            Log "ARM $Id sanity: $san"
            $markOut = & powershell -NoProfile -ExecutionPolicy Bypass -File $Logger -Mark 2>&1 | Out-String
            Add-Content -LiteralPath (Join-Path $LogsDir "$Id.logger.txt") -Value $markOut -Encoding UTF8
            Log "ARM $Id -Mark done"
        }

        $msg = "Execute the attached SPEC-010 smoke test prompt verbatim. You are arm $Id running model $Model. Post nothing."
        $argLine = @(
            'run', '-m', "`"$Model`"", '--auto', '--title', "`"SPEC-010 $Id`"", '--archived',
            '-f', "`"$PromptF`"", "`"$msg`""
        ) -join ' '
        $tOut = Join-Path $TransDir "$Id.stdout.txt"
        $tErr = Join-Path $TransDir "$Id.stderr.txt"
        $t0 = Get-Date
        $p = Start-Process -FilePath $Cli -ArgumentList $argLine -RedirectStandardOutput $tOut -RedirectStandardError $tErr -PassThru -NoNewWindow
        $done = $p.WaitForExit($TimeoutSec * 1000)
        if (-not $done) {
            Log "ARM $Id TIMEOUT after ${TimeoutSec}s -> killing process tree (PID $($p.Id))"
            taskkill /PID $p.Id /T /F 2>&1 | Out-Null
            $rec.status = 'timeout'
        } else {
            $rec.status = "exit-$($p.ExitCode)"
            Log "ARM $Id CLI exited code $($p.ExitCode)"
        }
        $rec.wall_s = [math]::Round(((Get-Date) - $t0).TotalSeconds, 1)

        if ($Local) {
            $logOut = & powershell -NoProfile -ExecutionPolicy Bypass -File $Logger -RunName "SPEC-010 $Id" -IncludeTurns 2>&1 | Out-String
            Add-Content -LiteralPath (Join-Path $LogsDir "$Id.logger.txt") -Value $logOut -Encoding UTF8
            $rowLine = ($logOut -split "`r?`n" | Where-Object { $_ -match '^\| \d{4}-\d{2}-\d{2} \|' } | Select-Object -Last 1)
            if ($rowLine) { $rec.log_row = $rowLine.TrimEnd() }
            Log "ARM $Id telemetry logged; row: $($rec.log_row)"
            $null = Save-MetricsSnapshot $Id
        }

        $pyOut = & python (Join-Path $Spec 'Extract-Spec010Draft.py') $Id $Drafts 2>&1 | Out-String
        Add-Content -LiteralPath (Join-Path $LogsDir "$Id.extract.txt") -Value $pyOut -Encoding UTF8
        try {
            $ex = $pyOut | ConvertFrom-Json
            if ($ex.found) {
                $rec.draft = [ordered]@{
                    session_id = $ex.session_id; model = $ex.model
                    wall_s = $ex.wall_s; messages = $ex.messages; compactions = $ex.compactions
                    peak_ctx = $ex.peak_ctx
                    tokens_input = $ex.tokens_input; tokens_output = $ex.tokens_output
                    tokens_reasoning = $ex.tokens_reasoning
                    final_text_chars = $ex.final_text_chars
                    draft_path = $ex.draft_path
                }
                Log "ARM $Id draft extracted: $($ex.final_text_chars) chars, comps=$($ex.compactions), peak_ctx=$($ex.peak_ctx)"
            } else {
                Log "ARM $Id NO session found by title 'SPEC-010 $Id'"
            }
        } catch { Log "ARM $Id extract parse FAILED: $($_.Exception.Message)" }
    } catch {
        $rec.status = "error: $($_.Exception.Message)"
        Log "ARM $Id ERROR: $($_.Exception.Message)"
    }
    Save-Result $Id $rec
    Log "=== ARM $Id DONE status=$($rec.status) wall=$($rec.wall_s)s ==="
}

function Set-PresetContext([string]$PresetId, [int]$Ctx) {
    $py = @"
import json, sys
from pathlib import Path
p = Path(r'C:\ProgramData\FleetPXE\models.json')
cat = json.loads(p.read_text(encoding='utf-8'))
for preset in cat['presets']:
    if preset['id'] == sys.argv[1]:
        preset['context'] = int(sys.argv[2])
        preset['label'] = preset['label'].replace('124K', sys.argv[2] + ' ctx').replace('64K', sys.argv[2] + ' ctx')
p.write_text(json.dumps(cat, indent=2) + '\n', encoding='utf-8')
print('context set:', sys.argv[1], sys.argv[2])
"@
    $out = $py | & python - $PresetId $Ctx 2>&1 | Out-String
    Log "Set-PresetContext $PresetId -> $Ctx : $out"
    $reg = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $FleetBin 'Register-OpenCodeHms.ps1') 2>&1 | Out-String
    Log "Register-OpenCodeHms: $(Flatten $reg)"
}

function Invoke-DeckSwap([string]$PresetId, [int]$TimeoutSec = 2100) {
    # Stream + boot a preset via Launch-HmsDeck.ps1 inside a watchdog job.
    $job = Start-Job -ScriptBlock {
        param($bin, $preset)
        powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $bin 'Launch-HmsDeck.ps1') -Preset $preset -NoHud 2>&1 | Out-String
    } -ArgumentList $FleetBin, $PresetId
    if (Wait-Job $job -Timeout $TimeoutSec) {
        $out = Receive-Job $job | Out-String
    } else {
        Stop-Job $job
        $out = "SWAP JOB TIMEOUT after ${TimeoutSec}s"
    }
    Remove-Job $job -Force
    return $out
}

function Invoke-Gate0B {
    if (Test-ArmDone 'GATE0B') { Log 'GATE0B skipped (result exists)'; return }
    Log '=== GATE 0B: swap HMS to deck-qwen4-smart ==='
    $rec = [ordered]@{ gate = 'GATE0B'; attempts = @(); final_ctx = $null; status = 'failed' }
    foreach ($ctx in @(126976, 98304, 65536)) {
        Log "GATE0B attempt ctx=$ctx ..."
        $cur = (Get-Content -LiteralPath $ModelsJson -Raw | ConvertFrom-Json).presets | Where-Object { $_.id -eq 'deck-qwen4-smart' }
        if ([int]$cur.context -ne $ctx) { Set-PresetContext 'deck-qwen4-smart' $ctx }
        $out = Invoke-DeckSwap 'deck-qwen4-smart'
        Add-Content -LiteralPath (Join-Path $LogsDir "gate0b.attempt-$ctx.txt") -Value $out -Encoding UTF8
        $h = Get-DeckHealth
        $attempt = [ordered]@{ ctx = $ctx; healthy = [bool]$h; model = $h.model; max_context = $h.max_context }
        $tail = ($out -split "`r?`n" | Select-Object -Last 12) -join ' | '
        Log "GATE0B ctx=$ctx health model=$($h.model) ctx=$($h.max_context) | launch tail: $tail"
        if ($h -and $h.loaded -and $h.model -eq 'deck-qwen4-smart') {
            # expert_slots collapse check (PolyStrata 0.1.66 catastrophic-failure guard)
            $slots = $null
            try {
                $mj = (Invoke-RestMethod -Uri 'http://127.0.0.1:8080/metrics' -TimeoutSec 10) | ConvertTo-Json -Depth 10 -Compress
                if ($mj -match '"expert_slots"[:\s]*(\d+)') { $slots = [int]$Matches[1] }
            } catch {}
            $attempt.expert_slots = $slots
            $san = Invoke-DeckSanity 'GATE0B'
            $attempt.sanity = $san
            Log "GATE0B ctx=$ctx expert_slots=$slots sanity=$san"
            $collapse = ($null -ne $slots -and $slots -lt 1000)
            if (-not $collapse -and $san -match 'SANITY OK') {
                $rec.final_ctx = $h.max_context; $rec.status = 'ok'
                $rec.attempts += $attempt
                break
            }
            $attempt.collapse = $collapse
        } else {
            $attempt.failed = $true
        }
        $rec.attempts += $attempt
    }
    Save-Result 'GATE0B' $rec
    Log "=== GATE 0B DONE status=$($rec.status) final_ctx=$($rec.final_ctx) ==="
}

function Invoke-RestoreDailyDriver {
    if (Test-ArmDone 'RESTORE') { Log 'RESTORE skipped (result exists)'; return }
    Log '=== POST-MATRIX: restore daily driver deck-qwen4-obliterated-t2 ==='
    $rec = [ordered]@{ gate = 'RESTORE'; status = 'failed'; health = $null; sanity = $null }
    try {
        $out = Invoke-DeckSwap 'deck-qwen4-obliterated-t2'
        Add-Content -LiteralPath (Join-Path $LogsDir 'restore.launch.txt') -Value $out -Encoding UTF8
        $h = Get-DeckHealth
        $rec.health = $h
        Log "RESTORE health: model=$($h.model) ctx=$($h.max_context) loaded=$($h.loaded)"
        if ($h -and $h.loaded -and $h.model -eq 'deck-qwen4-obliterated-t2') {
            $rec.sanity = Invoke-DeckSanity 'RESTORE'
            $rec.status = 'ok'
        }
        $reg = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $FleetBin 'Register-OpenCodeHms.ps1') 2>&1 | Out-String
        Log "RESTORE Register sync: $(Flatten $reg)"
    } catch {
        $rec.status = "error: $($_.Exception.Message)"
        Log "RESTORE ERROR: $($_.Exception.Message)"
    }
    Save-Result 'RESTORE' $rec
    Log "=== RESTORE DONE status=$($rec.status) ==="
}

# ---------------- MAIN ----------------
Log '############ SPEC-010 MATRIX RUN START ############'
$h0 = Get-DeckHealth
Log ("Preflight deck health: " + ($(if ($h0) { $h0 | ConvertTo-Json -Compress } else { 'DOWN' })))
if (-not $h0 -or -not $h0.loaded -or $h0.model -ne 'deck-qwen4-obliterated-t2') {
    Log 'ABORT: daily driver deck not healthy before Arm 1. Fix deck, then re-run (auto-resumes).'
    Save-Result 'ABORT' @{ reason = 'preflight deck unhealthy'; health = $h0 }
    exit 1
}
if (-not (Test-Path -LiteralPath $PromptF)) { Log "ABORT: prompt file missing: $PromptF"; exit 1 }
if (-not (Test-Path -LiteralPath $Cli)) { Log "ABORT: opencode-cli.exe missing: $Cli"; exit 1 }

# Arms 1-3: obliterated T=2 at 124K (deck already live)
Invoke-Arm 'OBL-T2-LOW'  'hms-pxe/deck-qwen4-obliterated-t2#low'  $true
Invoke-Arm 'OBL-T2-HIGH' 'hms-pxe/deck-qwen4-obliterated-t2#high' $true
Invoke-Arm 'OBL-T2-XHIGH' 'hms-pxe/deck-qwen4-obliterated-t2#xhigh' $true

# Arm 4: cloud control (no local telemetry)
Invoke-Arm 'DS-FREE' 'opencode/deepseek-v4.1-flash-free' $false

# Gate 0B + Arms 5-7: Q8_0 smart deck
Invoke-Gate0B
$g = $null
if (Test-Path -LiteralPath (Join-Path $Results 'GATE0B.json')) { $g = Get-Content -LiteralPath (Join-Path $Results 'GATE0B.json') -Raw | ConvertFrom-Json }
if ($g -and $g.status -eq 'ok') {
    Invoke-Arm 'Q8-LOW'   'hms-pxe/deck-qwen4-smart#low'  $true
    Invoke-Arm 'Q8-HIGH'  'hms-pxe/deck-qwen4-smart#high' $true
    Invoke-Arm 'Q8-XHIGH' 'hms-pxe/deck-qwen4-smart#xhigh' $true
} else {
    Log 'GATE0B FAILED at all fallback contexts -> skipping arms Q8-LOW/HIGH/XHIGH (recorded in results).'
}

# Post: restore daily driver
Invoke-RestoreDailyDriver

Save-Result 'MATRIX_COMPLETE' @{ finished = (Get-Date).ToString('o'); note = 'runner finished; see results/*.json, runner.log, smoke-test-log.md' }
Log '############ SPEC-010 MATRIX RUN END ############'
