# tools/verify_all.ps1 — Batería headless del repo (46 suites) + nativas opcionales, con resumen JSON.
#
# Uso:
#   pwsh -NoProfile -File tools/verify_all.ps1
#   pwsh -NoProfile -File tools/verify_all.ps1 -Native
#   pwsh -NoProfile -File tools/verify_all.ps1 -Suite iteration_23_i18n,iteration_20_hud
#
# Corre cada suite headless con APPDATA/MOMOI_TEST_APPDATA aislados en <WorkRoot>\profiles\<suite>,
# guarda logs en <WorkRoot>\logs y escribe <WorkRoot>\summary.json. Con -Native agrega las tres
# suites que requieren ventana real usando tools/run_native_suite.ps1 (evidencia en
# evidence/iteracion-24/release/native). No publica, no commitea, no toca perfiles reales.

[CmdletBinding()]
param(
    [string[]]$Suite = @(
        'iteration_23_i18n',
        'iteration_23_i18n_content',
        'iteration_23_i18n_ui',
        'iteration_23_hub',
        'iteration_23_settings',
        'iteration_23_loot',
        'iteration_23_affinity',
        'iteration_23_balance_data',
        'iteration_23_contract',
        'iteration_23_pressure',
        'iteration_24_i18n_lint',
        'iteration_24_ux',
        'iteration_24_i18n_battleview',
        'iteration_22_economy',
        'iteration_16_save_safety',
        'iteration_20_combat',
        'iteration_20_horde',
        'iteration_18_paladin_defender_route',
        'iteration_18_paladin_rebuff',
        'iteration_16_combat_runtime',
        'iteration_16_evolution',
        'iteration_16_hud_flow',
        'iteration_16_tree_progress',
        'iteration_17_audio',
        'iteration_17_boss_lock',
        'iteration_17_builds',
        'iteration_17_choice_cue',
        'iteration_17_control',
        'iteration_17_director',
        'iteration_17_enemies',
        'iteration_19_damage_summary',
        'iteration_16_forge',
        'iteration_16_item_inventory',
        'iteration_16_equipment_combat',
        'iteration_17_armory',
        'iteration_17_economy',
        'iteration_21_refuge',
        'iteration_22_refuge',
        'iteration_26_crit',
        'iteration_26_levels',
        'iteration_26_onboarding',
        'iteration_26_contrast',
        'iteration_27_history',
        'iteration_29_combat',
        'iteration_29_pressure',
        'iteration_29_switch'
    ),
    [string]$Repo = '',
    [string]$GodotExe = 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe',
    [string]$WorkRoot = 'C:\Users\jjmil\Documents\King dies rich KDR\work\iter24\release\verify',
    [int]$TimeoutSec = 420,
    [switch]$Native,
    [string]$NativeRunner = '',
    [int]$NativeTimeoutSec = 300,
    [switch]$KeepProfiles
)

$ErrorActionPreference = 'Stop'

if (-not $Repo) { $Repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path }
$Repo = [System.IO.Path]::GetFullPath($Repo)
if (-not $NativeRunner) { $NativeRunner = Join-Path $PSScriptRoot 'run_native_suite.ps1' }

$LogRoot = Join-Path $WorkRoot 'logs'
$ProfileRoot = Join-Path $WorkRoot 'profiles'
New-Item -ItemType Directory -Path $LogRoot -Force | Out-Null
New-Item -ItemType Directory -Path $ProfileRoot -Force | Out-Null

if (-not (Test-Path -LiteralPath (Join-Path $Repo 'project.godot'))) { throw "No se encontró project.godot en $Repo" }
if (-not (Test-Path -LiteralPath $GodotExe)) { throw "No se encontró Godot: $GodotExe" }

$forbidden = @('res://tmp/', 'res://output/', 'res://.playwright-cli/', 'res://artifacts/', 'res://CLAUDE.md')
$startedAt = (Get-Date).ToString('yyyy-MM-ddTHH:mm:sszzz')
$rows = New-Object System.Collections.Generic.List[object]
$failures = New-Object System.Collections.Generic.List[string]

function Get-ResultInfo {
    param([string]$LogPath, [int]$ExitCode)
    $line = $null
    $checks = $null
    $acceptance = $null
    if (Test-Path -LiteralPath $LogPath) {
        foreach ($l in Get-Content -LiteralPath $LogPath) {
            if ($l -match 'RESULT \| (PASS|FAIL)(?: \| (\d+))?') {
                $line = $l.Trim()
                if ($Matches[2]) { $checks = [int]$Matches[2] }
            }
            if ($l -match '"acceptance_pass"\s*:\s*(true|false)') { $acceptance = ($Matches[1] -eq 'true') }
        }
    }
    $status = 'FAIL'
    if ($ExitCode -eq 0 -and $line -and $line -match 'RESULT \| PASS') { $status = 'PASS' }
    elseif ($ExitCode -eq 0 -and $acceptance -eq $true) { $status = 'PASS' }
    return [pscustomobject]@{ status = $status; result_line = $line; checks = $checks; acceptance_pass = $acceptance }
}

Write-Output ('Repo: {0}' -f $Repo)
Write-Output ('Godot: {0}' -f $GodotExe)
Write-Output ('Suites headless: {0}' -f $Suite.Count)

$i = 0
foreach ($s in $Suite) {
    $i++
    $profile = Join-Path $ProfileRoot $s
    if (-not $KeepProfiles -and (Test-Path -LiteralPath $profile)) { Remove-Item -LiteralPath $profile -Recurse -Force }
    New-Item -ItemType Directory -Path $profile -Force | Out-Null
    $log = Join-Path $LogRoot ($s + '.log')
    $errLog = Join-Path $LogRoot ($s + '.log.err')
    $env:APPDATA = $profile
    $env:MOMOI_TEST_APPDATA = $profile

    $argLine = '--headless --path "{0}" --script "res://tests/{1}.gd"' -f $Repo, $s
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $proc = Start-Process -FilePath $GodotExe -ArgumentList $argLine -PassThru -NoNewWindow `
        -RedirectStandardOutput $log -RedirectStandardError $errLog
    $finished = $proc.WaitForExit($TimeoutSec * 1000)
    $sw.Stop()
    $exit = if ($finished) { $proc.ExitCode } else { 124 }
    if (-not $finished) { try { $proc.Kill($true) } catch { } }

    $info = Get-ResultInfo -LogPath $log -ExitCode $exit
    $status = if (-not $finished) { 'TIMEOUT' } else { $info.status }
    if ($status -ne 'PASS') { $failures.Add($s) }
    $rows.Add([ordered]@{
            suite       = $s
            status      = $status
            exit        = $exit
            elapsed_sec = [math]::Round($sw.Elapsed.TotalSeconds, 1)
            checks      = $info.checks
            result_line = $info.result_line
            acceptance_pass = $info.acceptance_pass
            log         = $log
            log_err     = $errLog
            profile     = $profile
            mode        = 'headless'
        })
    Write-Output ('[{0}/{1}] {2} | {3} | exit={4} | {5:N1}s' -f $i, $Suite.Count, $status, $s, $exit, $sw.Elapsed.TotalSeconds)
}

$nativeRows = New-Object System.Collections.Generic.List[object]
if ($Native) {
    Write-Output '--- nativas (ventana/render real) ---'
    if (-not (Test-Path -LiteralPath $NativeRunner)) { throw "No se encontró NativeRunner: $NativeRunner" }
    $nativeWorkRoot = Join-Path $WorkRoot 'native'
    foreach ($ns in @('hud', 'real_input', 'performance')) {
        $nativeLogRoot = Join-Path $nativeWorkRoot 'logs'
        $nativeLog = Join-Path $nativeLogRoot ('f6native_{0}.log' -f $ns)
        $out = & $NativeRunner -Suite $ns -TimeoutSec $NativeTimeoutSec -WorkRoot $nativeWorkRoot 2>&1 | Out-String
        $code = $LASTEXITCODE
        $nativeStatus = 'FAIL'
        if ($code -eq 0) {
            if ($ns -eq 'performance') {
                $jsonLine = $null
                if (Test-Path -LiteralPath $nativeLog) {
                    foreach ($l in Get-Content -LiteralPath $nativeLog) { if ($l -match 'ITERATION_20_FRAME_TIME \| ') { $jsonLine = $l.Substring($l.IndexOf('{')) } }
                }
                if ($jsonLine) {
                    try {
                        $j = $jsonLine | ConvertFrom-Json
                        if (@($j.problems).Count -eq 0 -and @($j.rows).Count -eq 8) { $nativeStatus = 'PASS' }
                    } catch { }
                }
            }
            elseif (Test-Path -LiteralPath $nativeLog) {
                if ((Get-Content -LiteralPath $nativeLog -Raw) -match 'RESULT \| PASS') { $nativeStatus = 'PASS' }
            }
        }
        if ($nativeStatus -ne 'PASS') { $failures.Add('native:' + $ns) }
        $nativeRows.Add([ordered]@{
                suite       = ('iteration_20_' + $ns)
                mode        = 'native'
                status      = $nativeStatus
                exit        = $code
                log         = $nativeLog
                native_root = $nativeWorkRoot
                output      = $out.Trim()
            })
        Write-Output ('NATIVE {0} | {1} | exit={2}' -f $nativeStatus, $ns, $code)
    }
}

$checksTotal = 0
foreach ($r in $rows) { if ($r.checks) { $checksTotal += [int]$r.checks } }

$summary = [ordered]@{
    schema        = 1
    generated_at  = (Get-Date).ToString('yyyy-MM-ddTHH:mm:sszzz')
    started_at    = $startedAt
    repo          = $Repo
    branch        = ((& git -C $Repo rev-parse --abbrev-ref HEAD) | Out-String).Trim()
    commit        = ((& git -C $Repo rev-parse HEAD) | Out-String).Trim()
    godot         = [ordered]@{ exe = $GodotExe; version = $null }
    isolation     = [ordered]@{ profile_root = $ProfileRoot; mode = 'APPDATA = MOMOI_TEST_APPDATA = profiles/<suite>' }
    headless      = [ordered]@{ total = $rows.Count; pass = @($rows | Where-Object { $_.status -eq 'PASS' }).Count; rows = $rows }
    native        = [ordered]@{ enabled = [bool]$Native; total = $nativeRows.Count; rows = $nativeRows }
    checks_total  = $checksTotal
    failures      = @($failures)
}
$bannerLog = if (Test-Path -LiteralPath (Join-Path $LogRoot ($Suite[0] + '.log'))) { Join-Path $LogRoot ($Suite[0] + '.log') } else { $null }
if ($bannerLog) {
    $first = Get-Content -LiteralPath $bannerLog -TotalCount 1
    if ($first -match 'Godot Engine v[0-9.]+') { $summary.godot.version = $Matches[0] }
}
$summaryPath = Join-Path $WorkRoot 'summary.json'
($summary | ConvertTo-Json -Depth 10) | Set-Content -LiteralPath $summaryPath -Encoding UTF8
Write-Output ('SUMMARY: {0}' -f $summaryPath)

$pass = @($rows | Where-Object { $_.status -eq 'PASS' }).Count
$fail = $rows.Count - $pass
Write-Output ('HEADLESS {0}/{1} PASS | checks={2}' -f $pass, $rows.Count, $checksTotal)
if ($Native) {
    $npass = @($nativeRows | Where-Object { $_.status -eq 'PASS' }).Count
    Write-Output ('NATIVE {0}/{1} PASS' -f $npass, $nativeRows.Count)
}
if ($failures.Count -gt 0) {
    Write-Output ('FAILURES: {0}' -f ($failures -join ', '))
    Write-Output 'RESULT | FAIL | verify all'
    exit 1
}
Write-Output ('RESULT | PASS | verify all ({0} suites)' -f $rows.Count)
exit 0
