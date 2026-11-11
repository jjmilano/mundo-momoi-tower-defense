# tools/run_native_suite.ps1 — Runner nativo parametrizado para las suites que exigen ventana/render real.
#
# Es un fork de work/momoi_f6/native/run_native_suite.ps1 con rutas y runners parametrizados, para que
# la evidencia de la iteración 24 no pise la evidencia commiteada de la iteración 23.
#
# Uso:
#   pwsh -NoProfile -File tools/run_native_suite.ps1 -Suite hud
#   pwsh -NoProfile -File tools/run_native_suite.ps1 -Suite performance -Label pass1
#   pwsh -NoProfile -File tools/run_native_suite.ps1 -Suite real_input -Repo "C:\...\Mundo Momoi"
#
# Requisitos: sesión interactiva de Windows (ventana nativa), Godot con render OpenGL, appdata aislado.
# No usar --headless: hud espera dibujo real, performance exige render nativo, real_input usa viewport real.

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('hud', 'performance', 'real_input')]
    [string]$Suite,

    [int]$TimeoutSec = 300,
    [switch]$ReuseProfile,

    [string]$Repo = '',
    [string]$GodotExe = 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe',
    [string]$WorkRoot = 'C:\Users\jjmil\Documents\King dies rich KDR\work\iter24\release\native',
    [string]$EvidenceRes = 'res://evidence/iteracion-24/release/native',
    [string]$Label = ''
)

$ErrorActionPreference = 'Stop'

if (-not $Repo) { $Repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path }
$Repo = [System.IO.Path]::GetFullPath($Repo)

$scriptFile = switch ($Suite) {
    'hud'         { 'iteration_20_hud.gd' }
    'performance' { 'iteration_20_performance.gd' }
    'real_input'  { 'iteration_20_real_input.gd' }
}

$suffix = if ($Label) { '_' + ($Label -replace '[^A-Za-z0-9_-]', '-') } else { '' }
$LogRoot = Join-Path $WorkRoot 'logs'
$ProfileRoot = Join-Path $WorkRoot 'profile'
$log = Join-Path $LogRoot ("f6native_{0}{1}.log" -f $Suite, $suffix)
$errLog = Join-Path $LogRoot ("f6native_{0}{1}.log.err" -f $Suite, $suffix)
$appData = Join-Path $ProfileRoot ($Suite + $suffix)

New-Item -ItemType Directory -Path $LogRoot -Force | Out-Null
New-Item -ItemType Directory -Path $ProfileRoot -Force | Out-Null
if (-not $ReuseProfile -and (Test-Path -LiteralPath $appData)) {
    Remove-Item -LiteralPath $appData -Recurse -Force
}
New-Item -ItemType Directory -Path $appData -Force | Out-Null

if (-not (Test-Path -LiteralPath (Join-Path $Repo 'project.godot'))) { throw "No se encontró project.godot en $Repo" }
if (-not (Test-Path -LiteralPath $GodotExe)) { throw "No se encontró Godot: $GodotExe" }
if (-not (Test-Path -LiteralPath (Join-Path $Repo ('tests\' + $scriptFile)))) { throw "No se encontró tests\$scriptFile en $Repo" }

# Aislamiento: APPDATA y MOMOI_TEST_APPDATA deben ser idénticos y absolutos.
$env:APPDATA = $appData
$env:MOMOI_TEST_APPDATA = $appData

$argsList = @('--path', $Repo, '--script', ('res://tests/' + $scriptFile), '--')
if ($Suite -ne 'real_input') {
    $evidenceDirRes = $EvidenceRes.TrimEnd('/') + '/' + $Suite
    if ($Label) { $evidenceDirRes = $evidenceDirRes + '/' + ($Label -replace '[^A-Za-z0-9_-]', '-') }
    $evidenceDirAbs = Join-Path $Repo (($evidenceDirRes -replace '^res://', '') -replace '/', '\')
    New-Item -ItemType Directory -Path $evidenceDirAbs -Force | Out-Null
    $argsList += @('--capture', '--capture-hold', ('--output-dir=' + $evidenceDirRes))
}
$argLine = ($argsList | ForEach-Object {
        if ($_ -match '[\s]') { '"{0}"' -f $_ } else { $_ }
    }) -join ' '

$started = Get-Date -Format 'yyyy-MM-ddTHH:mm:sszzz'
$sw = [System.Diagnostics.Stopwatch]::StartNew()
Write-Output ('SUITE={0} LABEL={1}' -f $Suite, $(if ($Label) { $Label } else { '(none)' }))
Write-Output ('STARTED={0}' -f $started)
Write-Output ('APPDATA={0}' -f $appData)
Write-Output ('CMD: "{0}" {1}' -f $GodotExe, $argLine)

$proc = Start-Process -FilePath $GodotExe -ArgumentList $argLine -PassThru -NoNewWindow `
    -RedirectStandardOutput $log -RedirectStandardError $errLog
$finished = $proc.WaitForExit($TimeoutSec * 1000)
$sw.Stop()

$elapsed = [math]::Round($sw.Elapsed.TotalSeconds, 1)
Write-Output ('ELAPSED_SEC={0}' -f $elapsed)
Write-Output ('LOG={0}' -f $log)
Write-Output ('LOG_ERR={0}' -f $errLog)
if (Test-Path -LiteralPath $errLog) {
    Write-Output ('STDERR_BYTES={0}' -f (Get-Item -LiteralPath $errLog).Length)
}

if (-not $finished) {
    try { $proc.Kill($true) } catch { }
    Write-Output 'TIMEOUT=true'
    Write-Output ('EXIT=124')
    exit 124
}

Write-Output 'TIMEOUT=false'
Write-Output ('EXIT={0}' -f $proc.ExitCode)
exit $proc.ExitCode
