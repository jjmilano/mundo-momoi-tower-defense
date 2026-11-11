# tools/verify_perf.ps1 — Gate automático de frame-time nativo.
#
# Corre `tests/iteration_20_performance.gd` en ventana nativa N pasadas (render real, sin
# --headless), parsea `frame-time.json` de cada pasada y falla si:
#   - `problems` del harness no está vacío,
#   - faltan casos (se esperan 2 ventanas × 4 densidades = 8 filas con 240 muestras),
#   - el p95 del caso de 40 enemigos supera `-P95LimitMs` en cualquiera de las dos ventanas.
#
# El reporte crudo de cada pasada queda en `<WorkRoot>\passNN\frame-time.json`; el resumen
# agregado (medias, rangos y varianza del caso 60) se escribe en `<WorkRoot>\summary.json` y se
# copia a `evidence/iteracion-25/perf/` junto con los crudos `passNN-frame-time.json`.
#
# Requisitos: sesión interactiva de Windows con render OpenGL (igual que
# `tools/run_native_suite.ps1 -Suite performance`), perfil APPDATA aislado por pasada.
#
# Uso:
#   pwsh -NoProfile -File tools/verify_perf.ps1
#   pwsh -NoProfile -File tools/verify_perf.ps1 -Passes 3 -P95LimitMs 16.6 -WorkRoot "C:\...\perf"
#   pwsh -NoProfile -File tools/verify_perf.ps1 -SkipEvidence     # no copia a evidence/

[CmdletBinding()]
param(
    [string]$Repo = '',
    [string]$GodotExe = 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe',
    [string]$WorkRoot = 'C:\Users\jjmil\Documents\King dies rich KDR\work\iter25\R4\perf',
    [int]$Passes = 5,
    [double]$P95LimitMs = 16.6,
    [int]$TimeoutSec = 420,
    [string]$EvidenceRoot = 'evidence/iteracion-25/perf',
    [switch]$SkipEvidence
)

$ErrorActionPreference = 'Stop'

if (-not $Repo) { $Repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path }
$Repo = [System.IO.Path]::GetFullPath($Repo)
$WorkRoot = [System.IO.Path]::GetFullPath($WorkRoot)

$scriptRes = 'res://tests/iteration_20_performance.gd'
$scriptAbs = Join-Path $Repo 'tests\iteration_20_performance.gd'
if (-not (Test-Path -LiteralPath (Join-Path $Repo 'project.godot'))) { throw "No se encontró project.godot en $Repo" }
if (-not (Test-Path -LiteralPath $GodotExe)) { throw "No se encontró Godot: $GodotExe" }
if (-not (Test-Path -LiteralPath $scriptAbs)) { throw "No se encontró $scriptAbs" }
if ($Passes -lt 1) { throw '-Passes debe ser >= 1' }

$expectedRows = 8
New-Item -ItemType Directory -Path $WorkRoot -Force | Out-Null

function Get-Median([double[]]$values) {
    if ($values.Count -eq 0) { return $null }
    $sorted = $values | Sort-Object
    $mid = [int][math]::Floor($sorted.Count / 2)
    if ($sorted.Count % 2 -eq 0) { return ($sorted[$mid - 1] + $sorted[$mid]) / 2.0 }
    return $sorted[$mid]
}

function Format-Ms($value) {
    if ($null -eq $value) { return '-' }
    return ('{0:F2}' -f [double]$value)
}

Write-Output ("PERF_REPO={0}" -f $Repo)
Write-Output ("PERF_GODOT={0}" -f $GodotExe)
Write-Output ("PERF_WORK={0}" -f $WorkRoot)
Write-Output ("PERF_PASSES={0} LIMIT_P95_40={1} ms" -f $Passes, $P95LimitMs)

$passResults = @()

for ($pass = 1; $pass -le $Passes; $pass++) {
    $tag = 'pass{0:D2}' -f $pass
    $passDir = Join-Path $WorkRoot $tag
    $profile = Join-Path $WorkRoot ('profile\' + $tag)
    $log = Join-Path $WorkRoot ($tag + '.out.log')
    $errLog = Join-Path $WorkRoot ($tag + '.err.log')

    if (Test-Path -LiteralPath $passDir) { Remove-Item -LiteralPath $passDir -Recurse -Force }
    if (Test-Path -LiteralPath $profile) { Remove-Item -LiteralPath $profile -Recurse -Force }
    New-Item -ItemType Directory -Path $passDir -Force | Out-Null
    New-Item -ItemType Directory -Path $profile -Force | Out-Null

    $env:APPDATA = $profile
    $env:MOMOI_TEST_APPDATA = $profile

    $argList = @(
        '--path', $Repo,
        '--script', $scriptRes,
        '--',
        '--capture', '--capture-hold',
        ('--output-dir=' + $passDir)
    )
    $argLine = ($argList | ForEach-Object {
            if ($_ -match '[\s]') { '"{0}"' -f $_ } else { $_ }
        }) -join ' '

    Write-Output ''
    Write-Output ("PASS {0}/{1} START {2}" -f $pass, $Passes, (Get-Date -Format 'yyyy-MM-ddTHH:mm:ss'))
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $proc = Start-Process -FilePath $GodotExe -ArgumentList $argLine -PassThru -NoNewWindow `
        -RedirectStandardOutput $log -RedirectStandardError $errLog
    $finished = $proc.WaitForExit($TimeoutSec * 1000)
    $sw.Stop()
    $elapsed = [math]::Round($sw.Elapsed.TotalSeconds, 1)

    $result = [ordered]@{
        pass = $pass
        tag = $tag
        elapsed_sec = $elapsed
        timeout = (-not $finished)
        exit = if ($finished) { $proc.ExitCode } else { 124 }
        frame_time_json = (Join-Path $passDir 'frame-time.json')
        log = $log
        log_err = $errLog
        problems = @()
        rows = @()
        gate_ok = $false
        gate_failures = @()
    }
    if (-not $finished) {
        try { $proc.Kill($true) } catch { }
        $result.problems += 'TIMEOUT: la pasada superó TimeoutSec.'
    }
    Write-Output ("PASS {0} END exit={1} elapsed={2}s timeout={3}" -f $pass, $result.exit, $elapsed, $result.timeout)

    $jsonPath = $result.frame_time_json
    if (-not (Test-Path -LiteralPath $jsonPath)) {
        $result.gate_failures += "No existe frame-time.json en $passDir"
    }
    else {
        $report = Get-Content -LiteralPath $jsonPath -Raw | ConvertFrom-Json
        $result.problems = @($report.problems | Where-Object { $_ -ne $null })
        $result.rows = @($report.rows)
        $result.machine = $report.machine
        $result.date_local = $report.date_local
        $result.method = $report.method

        if ($result.exit -ne 0) { $result.gate_failures += "exit=$($result.exit)" }
        if ($result.problems.Count -gt 0) { $result.gate_failures += 'problems no vacío' }
        if ($result.rows.Count -ne $expectedRows) {
            $result.gate_failures += ("filas={0} (esperadas {1})" -f $result.rows.Count, $expectedRows)
        }
        foreach ($row in $result.rows) {
            if ([int]$row.sample_count -ne 240) {
                $result.gate_failures += ("{0}x{1}/{2}: sample_count={3}" -f $row.window[0], $row.window[1], $row.enemies_requested, $row.sample_count)
            }
            if ([int]$row.enemies_requested -eq 40 -and [double]$row.wall_p95_ms -gt $P95LimitMs) {
                $result.gate_failures += ("{0}x{1} 40 vivos: p95={2:F2} ms > {3} ms" -f $row.window[0], $row.window[1], [double]$row.wall_p95_ms, $P95LimitMs)
            }
        }
    }

    $result.gate_ok = ($result.gate_failures.Count -eq 0)
    $passResults += [pscustomobject]$result

    $p95Lines = @()
    foreach ($row in $result.rows) {
        if ([int]$row.enemies_requested -eq 40) {
            $p95Lines += ("{0}x{1} p95={2} max={3} vivos_min={4}" -f $row.window[0], $row.window[1], (Format-Ms $row.wall_p95_ms), (Format-Ms $row.wall_max_ms), $row.enemies_alive_min)
        }
    }
    Write-Output ("PASS {0} 40-vivos: {1}" -f $pass, ($(if ($p95Lines.Count) { $p95Lines -join ' | ' } else { 'sin filas de 40' })))
    if ($result.gate_ok) {
        Write-Output ("PASS {0} GATE=PASS" -f $pass)
    }
    else {
        Write-Output ("PASS {0} GATE=FAIL :: {1}" -f $pass, ($result.gate_failures -join '; '))
    }
}

# Agregado: mediana y rango de p50/p95/máximo por caso, y varianza del caso de 60.
$cases = @()
$windows = @(1440, 393)
foreach ($window in $windows) {
    foreach ($count in @(18, 25, 40, 60)) {
        $rows = @()
        foreach ($pass in $passResults) {
            foreach ($row in $pass.rows) {
                if ([int]$row.window[0] -eq $window -and [int]$row.enemies_requested -eq $count) { $rows += $row }
            }
        }
        if ($rows.Count -eq 0) { continue }
        $p50 = [double[]]@($rows | ForEach-Object { [double]$_.wall_p50_ms })
        $p95 = [double[]]@($rows | ForEach-Object { [double]$_.wall_p95_ms })
        $max = [double[]]@($rows | ForEach-Object { [double]$_.wall_max_ms })
        $alive = [int[]]@($rows | ForEach-Object { [int]$_.enemies_alive_min })
        $cases += [pscustomobject][ordered]@{
            window = "$($window)x$($(if ($window -eq 1440) { 900 } else { 844 }))"
            window_px = @($window, $(if ($window -eq 1440) { 900 } else { 844 }))
            enemies_requested = $count
            passes = $rows.Count
            p50_median_ms = (Get-Median $p50)
            p50_range_ms = @(($p50 | Measure-Object -Minimum).Minimum, ($p50 | Measure-Object -Maximum).Maximum)
            p95_median_ms = (Get-Median $p95)
            p95_min_ms = ($p95 | Measure-Object -Minimum).Minimum
            p95_max_ms = ($p95 | Measure-Object -Maximum).Maximum
            max_observed_ms = ($max | Measure-Object -Maximum).Maximum
            enemies_alive_min = ($alive | Measure-Object -Minimum).Minimum
            p95_values = $p95
        }
    }
}

$failures = @()
foreach ($pass in $passResults) {
    foreach ($failure in $pass.gate_failures) { $failures += ("{0}: {1}" -f $pass.tag, $failure) }
}

$gateOk = ($failures.Count -eq 0)
$gitBranch = ''
$gitCommit = ''
$gitSubject = ''
try {
    $gitBranch = (& git -C $Repo rev-parse --abbrev-ref HEAD 2>$null)
    $gitCommit = (& git -C $Repo rev-parse HEAD 2>$null)
    $gitSubject = (& git -C $Repo log -1 --format=%s 2>$null)
} catch { }

$machine = if ($passResults.Count -gt 0 -and $passResults[0].machine) { $passResults[0].machine } else { $null }

$summary = [ordered]@{
    generated_at = (Get-Date -Format 'yyyy-MM-ddTHH:mm:sszzz')
    repo = $Repo
    branch = "$gitBranch".Trim()
    commit = "$gitCommit".Trim()
    commit_subject = "$gitSubject".Trim()
    godot = $GodotExe
    limit_p95_40_ms = $P95LimitMs
    expected_passes = $Passes
    machine = $machine
    gate = [ordered]@{
        ok = $gateOk
        failures = $failures
    }
    passes = @($passResults | ForEach-Object {
            [ordered]@{
                pass = $_.pass
                tag = $_.tag
                exit = $_.exit
                elapsed_sec = $_.elapsed_sec
                timeout = $_.timeout
                date_local = $_.date_local
                problems = $_.problems
                gate_ok = $_.gate_ok
                gate_failures = $_.gate_failures
                rows = $_.rows
            }
        })
    cases = $cases
}

$summaryPath = Join-Path $WorkRoot 'summary.json'
$summary | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $summaryPath -Encoding utf8
Write-Output ''
Write-Output ("SUMMARY: {0}" -f $summaryPath)

Write-Output ''
Write-Output 'CASE TABLE (mediana de p95 entre pasadas y rango)'
Write-Output ('{0,-10} {1,7} {2,10} {3,18} {4,10}' -f 'ventana', 'enem.', 'p50 med', 'p95 med (rango)', 'máx obs')
foreach ($case in $cases) {
    Write-Output ('{0,-10} {1,7} {2,10} {3,18} {4,10}' -f `
            $case.window, $case.enemies_requested, (Format-Ms $case.p50_median_ms), `
        (('{0} ({1}-{2})' -f (Format-Ms $case.p95_median_ms), (Format-Ms $case.p95_min_ms), (Format-Ms $case.p95_max_ms))), `
        (Format-Ms $case.max_observed_ms))
}

if (-not $SkipEvidence) {
    $evidenceAbs = Join-Path $Repo (($EvidenceRoot -replace '^res://', '') -replace '/', '\')
    New-Item -ItemType Directory -Path $evidenceAbs -Force | Out-Null
    foreach ($pass in $passResults) {
        if (Test-Path -LiteralPath $pass.frame_time_json) {
            Copy-Item -LiteralPath $pass.frame_time_json -Destination (Join-Path $evidenceAbs ($pass.tag + '-frame-time.json')) -Force
        }
    }
    Copy-Item -LiteralPath $summaryPath -Destination (Join-Path $evidenceAbs 'verify-perf-summary.json') -Force
    Write-Output ("EVIDENCE: {0}" -f $evidenceAbs)
}

if ($gateOk) {
    Write-Output ("RESULT | PASS | perf gate ({0} pasadas, p95 40 vivos <= {1} ms)" -f $Passes, $P95LimitMs)
    exit 0
}
Write-Output ("RESULT | FAIL | perf gate: {0}" -f ($failures -join '; '))
exit 1
