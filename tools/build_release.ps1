# tools/build_release.ps1 — Export reproducible de Mundo Momoi (Windows + Web) con MANIFEST.json.
#
# Uso:
#   pwsh -NoProfile -File tools/build_release.ps1
#   pwsh -NoProfile -File tools/build_release.ps1 -SkipWeb
#   pwsh -NoProfile -File tools/build_release.ps1 -BaselineExe exports/iteracion-23/windows/MundoMomoi.exe
#
# Requisitos: Godot 4.7.2 (export templates instaladas), git disponible, proyecto importado (.godot).
# Aislamiento: el export corre con APPDATA apuntando a <WorkRoot>\profile_export y un junction a
# las export templates reales, para no escribir en el perfil real del usuario.
# No publica, no commitea: solo exporta a disco y escribe el manifiesto.

[CmdletBinding()]
param(
    [string]$Repo = '',
    [string]$GodotExe = 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe',
    [string]$OutputRoot = '',
    [string]$WorkRoot = 'C:\Users\jjmil\Documents\King dies rich KDR\work\iter24\release',
    [string]$PresetWindows = 'Windows Desktop',
    [string]$PresetWeb = 'Web',
    [string]$WebOutputName = 'index.html',
    [string]$BaselineExe = '',
    [switch]$SkipWindows,
    [switch]$SkipWeb,
    [int]$TimeoutSec = 900
)

$ErrorActionPreference = 'Stop'

if (-not $Repo) { $Repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path }
if (-not $OutputRoot) { $OutputRoot = Join-Path $Repo 'exports\iter24' }
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$BuildLogRoot = Join-Path $WorkRoot 'build'
New-Item -ItemType Directory -Path $BuildLogRoot -Force | Out-Null
New-Item -ItemType Directory -Path $WorkRoot -Force | Out-Null

function Get-Sha256([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-ForbiddenHits([string]$LogPath, [string[]]$Patterns) {
    $result = [ordered]@{}
    foreach ($p in $Patterns) { $result[$p] = 0 }
    if (-not (Test-Path -LiteralPath $LogPath)) { return $result }
    $counts = @{}
    foreach ($line in Get-Content -LiteralPath $LogPath) {
        if ($line -notmatch 'Storing File') { continue }
        foreach ($p in $Patterns) {
            if ($line -like ('*' + $p + '*')) { $counts[$p] = 1 + ($counts[$p] + 0) }
        }
    }
    foreach ($p in $Patterns) { $result[$p] = if ($counts.ContainsKey($p)) { $counts[$p] } else { 0 } }
    return $result
}

function Invoke-Export {
    param(
        [string]$Label,
        [string]$Preset,
        [string]$OutPath,
        [string]$OutDir
    )
    New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $log = Join-Path $BuildLogRoot ("{0}-{1}.log" -f $Label, $stamp)
    $errLog = Join-Path $BuildLogRoot ("{0}-{1}.log.err" -f $Label, $stamp)
    $argLine = '--headless --path "{0}" --export-release "{1}" "{2}"' -f $Repo, $Preset, $OutPath
    Write-Output ('[{0}] CMD: "{1}" {2}' -f $Label, $GodotExe, $argLine)
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $proc = Start-Process -FilePath $GodotExe -ArgumentList $argLine -PassThru -NoNewWindow `
        -RedirectStandardOutput $log -RedirectStandardError $errLog
    $finished = $proc.WaitForExit($TimeoutSec * 1000)
    $sw.Stop()
    if (-not $finished) {
        try { $proc.Kill($true) } catch { }
        throw ("Export {0} excedió {1}s (timeout); log: {2}" -f $Label, $TimeoutSec, $log)
    }
    $info = [ordered]@{
        preset      = $Preset
        invocation  = ('"{0}" {1}' -f $GodotExe, $argLine)
        out         = $OutPath
        out_dir     = $OutDir
        log         = $log
        log_err     = $errLog
        exit        = $proc.ExitCode
        elapsed_sec = [math]::Round($sw.Elapsed.TotalSeconds, 1)
    }
    Write-Output ('[{0}] exit={1} {2:N1}s' -f $Label, $proc.ExitCode, $sw.Elapsed.TotalSeconds)
    if ($proc.ExitCode -ne 0) {
        $tail = if (Test-Path -LiteralPath $log) { (Get-Content -LiteralPath $log -Tail 12) -join "`n" } else { '(sin log)' }
        throw ("Export {0} falló con exit {1}.`n{2}" -f $Label, $proc.ExitCode, $tail)
    }
    return [pscustomobject]$info
}

# --- Validaciones previas -----------------------------------------------------
if (-not (Test-Path -LiteralPath (Join-Path $Repo 'project.godot'))) { throw "No se encontró project.godot en $Repo" }
if (-not (Test-Path -LiteralPath $GodotExe)) { throw "No se encontró Godot: $GodotExe" }
if (-not (Test-Path -LiteralPath (Join-Path $Repo 'export_presets.cfg'))) { throw "No se encontró export_presets.cfg en $Repo" }
if (-not $SkipWindows -and -not $SkipWeb) { } # exporta ambos por defecto

# --- Aislamiento de perfil de Godot ------------------------------------------
$realAppData = $env:APPDATA
$profileDir = Join-Path $WorkRoot 'profile_export'
New-Item -ItemType Directory -Path $profileDir -Force | Out-Null
$profileGodot = Join-Path $profileDir 'Godot'
New-Item -ItemType Directory -Path $profileGodot -Force | Out-Null
$templateLink = Join-Path $profileGodot 'export_templates'
$templateSource = Join-Path $realAppData 'Godot\export_templates'
$isolation = [ordered]@{
    profile           = $profileDir
    templates_link    = $templateLink
    templates_source  = if (Test-Path -LiteralPath $templateSource) { $templateSource } else { $null }
}
if (-not (Test-Path -LiteralPath $templateLink) -and (Test-Path -LiteralPath $templateSource)) {
    New-Item -ItemType Junction -Path $templateLink -Target $templateSource | Out-Null
    $isolation['junction_created'] = $true
}
$env:APPDATA = $profileDir
$env:MOMOI_TEST_APPDATA = $profileDir
Write-Output ('APPDATA aislado: {0}' -f $profileDir)

# --- Metadata del repo -------------------------------------------------------
function Invoke-Git { param([string[]]$GitArgs) & git -C $Repo @GitArgs 2>$null }
$commit = (Invoke-Git @('rev-parse','HEAD') | Out-String).Trim()
$branch = (Invoke-Git @('rev-parse','--abbrev-ref','HEAD') | Out-String).Trim()
$subject = (Invoke-Git @('log','-1','--pretty=%s') | Out-String).Trim()
$dirtyTracked = @(Invoke-Git @('status','--porcelain','--untracked-files=no') | Where-Object { $_ -and $_.Trim() })
$presetsSha = Get-Sha256 (Join-Path $Repo 'export_presets.cfg')

$forbiddenPatterns = @(
    'res://tmp/',
    'res://output/',
    'res://.playwright-cli/',
    'res://artifacts/',
    'res://CLAUDE.md',
    'res://Jugar.cmd',
    'res://AGENTS.md',
    'res://tools/'
)

$startedAt = (Get-Date).ToString('yyyy-MM-ddTHH:mm:sszzz')
$exports = [ordered]@{}

# --- Export Windows ----------------------------------------------------------
if (-not $SkipWindows) {
    $winDir = Join-Path $OutputRoot 'windows'
    if (Test-Path -LiteralPath $winDir) { Remove-Item -LiteralPath $winDir -Recurse -Force }
    New-Item -ItemType Directory -Path $winDir -Force | Out-Null
    $winOut = Join-Path $winDir 'MundoMomoi.exe'
    $win = Invoke-Export -Label 'windows' -Preset $PresetWindows -OutPath $winOut -OutDir $winDir
    if (-not (Test-Path -LiteralPath $winOut)) { throw "El export Windows terminó con exit 0 pero no existe $winOut" }
    $winFile = Get-Item -LiteralPath $winOut
    $hits = Get-ForbiddenHits -LogPath $win.log -Patterns $forbiddenPatterns
    $exports['windows'] = [ordered]@{
        preset        = $win.preset
        invocation    = $win.invocation
        output        = $winOut
        bytes         = $winFile.Length
        sha256        = Get-Sha256 $winOut
        exit          = $win.exit
        elapsed_sec   = $win.elapsed_sec
        log           = $win.log
        log_err       = $win.log_err
        forbidden_hits = $hits
        forbidden_total = (@($hits.Values) | Measure-Object -Sum).Sum
    }
    if ($exports['windows'].forbidden_total -gt 0) {
        Write-Warning ('El paquete Windows incluye archivos prohibidos: {0}' -f ($hits | ConvertTo-Json -Compress))
    }
    if ($BaselineExe -and (Test-Path -LiteralPath $BaselineExe)) {
        $baseBytes = (Get-Item -LiteralPath $BaselineExe).Length
        $exports['windows']['baseline_exe'] = (Resolve-Path -LiteralPath $BaselineExe).Path
        $exports['windows']['baseline_bytes'] = $baseBytes
        $exports['windows']['saved_bytes'] = $baseBytes - $winFile.Length
        $exports['windows']['saved_pct'] = [math]::Round(100.0 * ($baseBytes - $winFile.Length) / $baseBytes, 2)
    }
}

# --- Export Web --------------------------------------------------------------
if (-not $SkipWeb) {
    $webDir = Join-Path $OutputRoot 'web'
    if (Test-Path -LiteralPath $webDir) { Remove-Item -LiteralPath $webDir -Recurse -Force }
    New-Item -ItemType Directory -Path $webDir -Force | Out-Null
    $webOut = Join-Path $webDir $WebOutputName
    $web = Invoke-Export -Label 'web' -Preset $PresetWeb -OutPath $webOut -OutDir $webDir
    if (-not (Test-Path -LiteralPath $webOut)) { throw "El export Web terminó con exit 0 pero no existe $webOut" }
    $webFiles = @(Get-ChildItem -LiteralPath $webDir -File | Sort-Object Name | ForEach-Object {
        [ordered]@{ name = $_.Name; bytes = $_.Length; sha256 = Get-Sha256 $_.FullName }
    })
    $hits = Get-ForbiddenHits -LogPath $web.log -Patterns $forbiddenPatterns
    $exports['web'] = [ordered]@{
        preset        = $web.preset
        invocation    = $web.invocation
        output        = $webOut
        output_dir    = $webDir
        files         = $webFiles
        total_bytes   = (@($webFiles | ForEach-Object { $_.bytes }) | Measure-Object -Sum).Sum
        exit          = $web.exit
        elapsed_sec   = $web.elapsed_sec
        log           = $web.log
        log_err       = $web.log_err
        forbidden_hits = $hits
        forbidden_total = (@($hits.Values) | Measure-Object -Sum).Sum
    }
    if ($exports['web'].forbidden_total -gt 0) {
        Write-Warning ('El paquete Web incluye archivos prohibidos: {0}' -f ($hits | ConvertTo-Json -Compress))
    }
}

# --- Manifiesto --------------------------------------------------------------
$godotVersion = $null
$bannerLog = if ($exports.Contains('windows')) { $exports['windows'].log } elseif ($exports.Contains('web')) { $exports['web'].log } else { $null }
if ($bannerLog -and (Test-Path -LiteralPath $bannerLog)) {
    $first = Get-Content -LiteralPath $bannerLog -TotalCount 1
    if ($first -match 'Godot Engine v[0-9]+\.[0-9]+\.[0-9]+(?:[.-][A-Za-z0-9]+)*') { $godotVersion = $Matches[0] }
}

$manifest = [ordered]@{
    schema            = 1
    generated_at      = (Get-Date).ToString('yyyy-MM-ddTHH:mm:sszzz')
    started_at        = $startedAt
    repo              = $Repo
    branch            = $branch
    commit            = $commit
    commit_subject    = $subject
    tracked_dirty_count = $dirtyTracked.Count
    tracked_dirty_files = @($dirtyTracked | ForEach-Object { $_.Trim() } | Select-Object -First 40)
    export_presets    = [ordered]@{
        path   = 'export_presets.cfg'
        sha256 = $presetsSha
    }
    godot             = [ordered]@{
        exe     = $GodotExe
        sha256  = Get-Sha256 $GodotExe
        version = $godotVersion
    }
    isolation         = $isolation
    exports           = $exports
    checks            = [ordered]@{
        windows_ok        = if ($exports.Contains('windows')) { ($exports['windows'].exit -eq 0 -and $exports['windows'].bytes -gt 0) } else { $null }
        web_ok            = if ($exports.Contains('web')) { ($exports['web'].exit -eq 0 -and $exports['web'].total_bytes -gt 0) } else { $null }
        forbidden_clean   = (@($exports.Values | ForEach-Object { $_.forbidden_total }) | Measure-Object -Sum).Sum -eq 0
    }
}
$manifestPath = Join-Path $OutputRoot 'MANIFEST.json'
($manifest | ConvertTo-Json -Depth 12) | Set-Content -LiteralPath $manifestPath -Encoding UTF8
Write-Output ('MANIFEST: {0}' -f $manifestPath)

# --- Resumen y salida --------------------------------------------------------
$problems = New-Object System.Collections.Generic.List[string]
if ($exports.Contains('windows') -and $exports['windows'].exit -ne 0) { $problems.Add('Windows export exit != 0') }
if ($exports.Contains('web') -and $exports['web'].exit -ne 0) { $problems.Add('Web export exit != 0') }
if (-not $manifest.checks.forbidden_clean) { $problems.Add('Archivos prohibidos empaquetados (ver forbidden_hits)') }
if ($exports.Contains('windows')) {
    $w = $exports['windows']
    Write-Output ('WINDOWS: {0:N0} B ({1:N2} MiB) exit={2} {3:N1}s' -f $w.bytes, ($w.bytes / 1MB), $w.exit, $w.elapsed_sec)
    if ($w.Contains('saved_bytes')) { Write-Output ('  ahorro vs baseline: {0:N0} B ({1}%)' -f $w.saved_bytes, $w.saved_pct) }
}
if ($exports.Contains('web')) {
    $w = $exports['web']
    Write-Output ('WEB: {0:N0} B en {1} archivos exit={2} {3:N1}s' -f $w.total_bytes, @($w.files).Count, $w.exit, $w.elapsed_sec)
}
Write-Output ('FORBIDDEN_CLEAN={0}' -f $manifest.checks.forbidden_clean)
if ($problems.Count -gt 0) {
    $problems | ForEach-Object { Write-Output ('PROBLEM: {0}' -f $_) }
    exit 1
}
Write-Output 'RESULT | PASS | release build'
exit 0
