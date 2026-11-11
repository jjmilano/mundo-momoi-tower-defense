# tools/package_release.ps1 — Empaqueta un export ya verificado en ZIPs de publicación + SHA256SUMS.
#
# Uso:
#   pwsh -NoProfile -File tools/package_release.ps1
#   pwsh -NoProfile -File tools/package_release.ps1 -ReleaseRoot exports/iter25-release -Label iter25
#   pwsh -NoProfile -File tools/package_release.ps1 -VerifyOnly
#
# Entrada: <ReleaseRoot>\MANIFEST.json (lo escribe tools/build_release.ps1) + carpetas web/ y windows/.
# Salida:  mundo-momoi-web-<label>.zip, mundo-momoi-windows-<label>.zip, SHA256SUMS.txt, PACKAGES.json.
# No publica ni commitea: sólo empaqueta y verifica integridad.

[CmdletBinding()]
param(
    [string]$Repo = '',
    [string]$ReleaseRoot = '',
    [string]$Label = 'iter25',
    [string]$WorkRoot = 'C:\Users\jjmil\Documents\King dies rich KDR\work\iter25\R2\package',
    [switch]$SkipExtractCheck,
    [switch]$VerifyOnly
)

$ErrorActionPreference = 'Stop'

if (-not $Repo) { $Repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path }
if (-not $ReleaseRoot) { $ReleaseRoot = Join-Path $Repo 'exports\iter25-release' }
$ReleaseRoot = [System.IO.Path]::GetFullPath($ReleaseRoot)
$WorkRoot = [System.IO.Path]::GetFullPath($WorkRoot)
New-Item -ItemType Directory -Path $WorkRoot -Force | Out-Null

function Get-Sha256([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Format-Bytes([long]$Bytes) {
    if ($Bytes -ge 1MB) { return ('{0:N2} MiB' -f ($Bytes / 1MB)) }
    if ($Bytes -ge 1KB) { return ('{0:N1} KiB' -f ($Bytes / 1KB)) }
    return ('{0} B' -f $Bytes)
}

$manifestPath = Join-Path $ReleaseRoot 'MANIFEST.json'
$sumsPath = Join-Path $ReleaseRoot 'SHA256SUMS.txt'
$packagesPath = Join-Path $ReleaseRoot 'PACKAGES.json'

# --- Modo verificación: recalcula lo declarado y compara ----------------------
if ($VerifyOnly) {
    if (-not (Test-Path -LiteralPath $sumsPath)) { throw "No existe $sumsPath" }
    if (-not (Test-Path -LiteralPath $packagesPath)) { throw "No existe $packagesPath" }
    $problems = New-Object System.Collections.Generic.List[string]
    $checked = 0
    foreach ($line in Get-Content -LiteralPath $sumsPath) {
        if ($line -notmatch '^([0-9a-f]{64})\s\s(.+)$') { continue }
        $expected = $Matches[1]
        $rel = $Matches[2].Trim()
        $full = Join-Path $ReleaseRoot $rel
        $actual = Get-Sha256 $full
        $checked++
        if (-not $actual) { $problems.Add("falta: $rel") }
        elseif ($actual -ne $expected) { $problems.Add("sha256 no coincide: $rel") }
    }
    $packages = Get-Content -LiteralPath $packagesPath -Raw | ConvertFrom-Json
    foreach ($p in $packages.packages) {
        $full = Join-Path $ReleaseRoot $p.path
        $actual = Get-Sha256 $full
        $checked++
        if (-not $actual) { $problems.Add("falta paquete: $($p.path)") }
        elseif ($actual -ne $p.sha256) { $problems.Add("sha256 de paquete no coincide: $($p.path)") }
        elseif ((Get-Item -LiteralPath $full).Length -ne $p.bytes) { $problems.Add("tamaño de paquete no coincide: $($p.path)") }
    }
    Write-Output ('VERIFY: {0} hashes comprobados' -f $checked)
    if ($problems.Count -gt 0) {
        $problems | ForEach-Object { Write-Output ('PROBLEM: {0}' -f $_) }
        Write-Output 'RESULT | FAIL | release package verify'
        exit 1
    }
    Write-Output 'RESULT | PASS | release package verify'
    exit 0
}

# --- Validaciones de entrada -------------------------------------------------
if (-not (Test-Path -LiteralPath $manifestPath)) {
    throw "No existe MANIFEST.json en $ReleaseRoot (corré tools/build_release.ps1 -OutputRoot '$ReleaseRoot')"
}
$manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
$problems = New-Object System.Collections.Generic.List[string]

if (-not $manifest.checks.windows_ok) { $problems.Add('MANIFEST: windows_ok no es true') }
if (-not $manifest.checks.web_ok) { $problems.Add('MANIFEST: web_ok no es true') }
if (-not $manifest.checks.forbidden_clean) { $problems.Add('MANIFEST: forbidden_clean no es true') }
if ($manifest.tracked_dirty_count -ne 0) {
    Write-Warning ('El export se generó con {0} archivos tracked sucios' -f $manifest.tracked_dirty_count)
}

$winExe = Join-Path $ReleaseRoot 'windows\MundoMomoi.exe'
$webDir = Join-Path $ReleaseRoot 'web'
$webIndex = Join-Path $webDir 'index.html'
if (-not (Test-Path -LiteralPath $winExe)) { $problems.Add('falta windows/MundoMomoi.exe') }
if (-not (Test-Path -LiteralPath $webIndex)) { $problems.Add('falta web/index.html') }

# Recalcular hashes declarados en el MANIFEST (integridad del export).
$manifestChecks = 0
if (Test-Path -LiteralPath $winExe) {
    $actual = Get-Sha256 $winExe
    $manifestChecks++
    if ($actual -ne $manifest.exports.windows.sha256) { $problems.Add('sha256 de windows/MundoMomoi.exe no coincide con MANIFEST') }
    if ((Get-Item -LiteralPath $winExe).Length -ne $manifest.exports.windows.bytes) { $problems.Add('tamaño de windows/MundoMomoi.exe no coincide con MANIFEST') }
}
if (Test-Path -LiteralPath $webDir) {
    foreach ($f in $manifest.exports.web.files) {
        $full = Join-Path $webDir $f.name
        $actual = Get-Sha256 $full
        $manifestChecks++
        if (-not $actual) { $problems.Add("falta web/$($f.name)") }
        elseif ($actual -ne $f.sha256) { $problems.Add("sha256 de web/$($f.name) no coincide con MANIFEST") }
    }
}

$licenses = [ordered]@{
    'licenses/Godot.txt'                 = Join-Path $Repo 'assets\third_party_notices\GODOT_LICENSE.txt'
    'licenses/Kenney-Tiny-Town.txt'      = Join-Path $Repo 'assets\vendor\kenney_tiny_town\source\License.txt'
    'licenses/Kenney-Tiny-Dungeon.txt'   = Join-Path $Repo 'assets\vendor\kenney_tiny_dungeon\source\License.txt'
    'licenses/Pixelify-Sans.txt'         = Join-Path $Repo 'assets\fonts\OFL.txt'
    'licenses/Atkinson-Hyperlegible.txt' = Join-Path $Repo 'assets\fonts\atkinson\OFL.txt'
    'licenses/ASSETS.md'                 = Join-Path $Repo 'assets\vendor\README.md'
}
foreach ($name in $licenses.Keys) {
    if (-not (Test-Path -LiteralPath $licenses[$name])) { $problems.Add("falta licencia: $name <- $($licenses[$name])") }
}

$readmeText = @"
Mundo Momoi — prototipo $Label
El árbol dispara hacia donde apuntas; todos los guardianes atacan solos.
Selecciona un guardián con su retrato o Q/E para activar sus poderes.
Poderes: botones inferiores o 1/2. Emergencia: R. Pausa: espacio.
Progreso local: no se transfiere automáticamente desde otro sitio o navegador.
Balance y arte en desarrollo. Web móvil y teléfono físico pendientes de validación.
Proyecto desarrollado con asistencia de IA; créditos de recursos en licenses/.
Fuente exportada: $($manifest.commit) ($($manifest.branch)) — $($manifest.commit_subject)
"@

if ($problems.Count -gt 0) {
    $problems | ForEach-Object { Write-Output ('PROBLEM: {0}' -f $_) }
    Write-Output 'RESULT | FAIL | release package'
    exit 1
}
Write-Output ('Export verificado contra MANIFEST: {0} hashes' -f $manifestChecks)

# --- Armado de ZIPs ----------------------------------------------------------
$limits = @{ maxEntries = 1000; maxTotal = 500MB; maxFile = 200MB; maxName = 240 }

function New-ReleaseZip {
    param([string]$Platform, [hashtable]$Entries, [string]$ZipPath)

    if ($Entries.Count -gt $limits.maxEntries) { throw "$Platform`: $($Entries.Count) entradas > $($limits.maxEntries)" }
    $total = 0
    foreach ($name in $Entries.Keys) {
        if ($name.Length -gt $limits.maxName) { throw "$Platform`: nombre demasiado largo: $name" }
        $len = (Get-Item -LiteralPath $Entries[$name]).Length
        if ($len -gt $limits.maxFile) { throw "$Platform`: archivo > $($limits.maxFile): $name" }
        $total += $len
    }
    if ($total -gt $limits.maxTotal) { throw "$Platform`: total > $($limits.maxTotal)" }

    if (Test-Path -LiteralPath $ZipPath) { Remove-Item -LiteralPath $ZipPath -Force }
    $fs = [System.IO.File]::Open($ZipPath, [System.IO.FileMode]::CreateNew)
    try {
        $archive = New-Object System.IO.Compression.ZipArchive($fs, [System.IO.Compression.ZipArchiveMode]::Create, $true)
        try {
            foreach ($name in ($Entries.Keys | Sort-Object)) {
                $src = $Entries[$name]
                $entry = $archive.CreateEntry($name, [System.IO.Compression.CompressionLevel]::Optimal)
                $entry.LastWriteTime = (Get-Item -LiteralPath $src).LastWriteTime
                $out = $entry.Open()
                $in = [System.IO.File]::OpenRead($src)
                try { $in.CopyTo($out) } finally { $in.Dispose(); $out.Dispose() }
            }
            $entry = $archive.CreateEntry('LEEME.txt', [System.IO.Compression.CompressionLevel]::Optimal)
            $out = $entry.Open()
            $bytes = (New-Object System.Text.UTF8Encoding($false)).GetBytes(($readmeText -replace "`r`n", "`n"))
            try { $out.Write($bytes, 0, $bytes.Length) } finally { $out.Dispose() }
        } finally { $archive.Dispose() }
    } finally { $fs.Dispose() }

    # Verificación del ZIP recién creado: CRC + nombres esperados.
    $zip = [System.IO.Compression.ZipFile]::OpenRead($ZipPath)
    try {
        $names = @($zip.Entries | ForEach-Object { $_.FullName })
        foreach ($name in $Entries.Keys) { if ($names -notcontains $name) { throw "$Platform`: falta $name en el ZIP" } }
        if ($names -notcontains 'LEEME.txt') { throw "$Platform`: falta LEEME.txt en el ZIP" }
        foreach ($entry in $zip.Entries) {
            if ($entry.FullName -eq 'LEEME.txt') { continue }
            $stream = $entry.Open()
            $buffer = New-Object byte[] 65536
            try { while ($stream.Read($buffer, 0, $buffer.Length) -gt 0) { } } finally { $stream.Dispose() }
        }
        $count = $names.Count
    } finally { $zip.Dispose() }
    return [pscustomobject]@{ path = $ZipPath; bytes = (Get-Item -LiteralPath $ZipPath).Length; sha256 = (Get-Sha256 $ZipPath); entries = $count; names = $names }
}

$webEntries = @{}
foreach ($f in Get-ChildItem -LiteralPath $webDir -File) { $webEntries[$f.Name] = $f.FullName }
foreach ($name in $licenses.Keys) { $webEntries[$name] = $licenses[$name] }
if (-not $webEntries.ContainsKey('index.html')) { throw 'El ZIP web requiere index.html en la raíz' }

$winEntries = @{}
foreach ($f in Get-ChildItem -LiteralPath (Join-Path $ReleaseRoot 'windows') -File) { $winEntries[$f.Name] = $f.FullName }
foreach ($name in $licenses.Keys) { $winEntries[$name] = $licenses[$name] }
if (-not $winEntries.ContainsKey('MundoMomoi.exe')) { throw 'El ZIP de Windows requiere MundoMomoi.exe' }

$webZip = Join-Path $ReleaseRoot ("mundo-momoi-web-{0}.zip" -f $Label)
$winZip = Join-Path $ReleaseRoot ("mundo-momoi-windows-{0}.zip" -f $Label)
$webPkg = New-ReleaseZip -Platform 'web' -Entries $webEntries -ZipPath $webZip
$winPkg = New-ReleaseZip -Platform 'windows' -Entries $winEntries -ZipPath $winZip

# --- SHA256SUMS.txt ----------------------------------------------------------
$sums = New-Object System.Collections.Generic.List[string]
$sumTargets = New-Object System.Collections.Generic.List[string]
$sumTargets.Add([System.IO.Path]::GetFileName($webZip))
$sumTargets.Add([System.IO.Path]::GetFileName($winZip))
$sumTargets.Add('windows/MundoMomoi.exe')
$sumTargets.Add('web/index.html')
foreach ($f in Get-ChildItem -LiteralPath $webDir -File | Where-Object { $_.Extension -in @('.wasm', '.pck', '.js') } | Sort-Object Name) {
    $sumTargets.Add('web/' + $f.Name)
}
foreach ($rel in $sumTargets) {
    $full = Join-Path $ReleaseRoot $rel
    $hash = Get-Sha256 $full
    if (-not $hash) { throw "No se pudo hashear $rel" }
    $sums.Add(('{0}  {1}' -f $hash, ($rel -replace '\\', '/')))
}
Set-Content -LiteralPath $sumsPath -Value $sums -Encoding UTF8
Write-Output ('SHA256SUMS: {0} entradas -> {1}' -f $sums.Count, $sumsPath)

# --- Verificación de extracción ---------------------------------------------
$extract = [ordered]@{}
if (-not $SkipExtractCheck) {
    foreach ($pkg in @($webPkg, $winPkg)) {
        $platform = if ($pkg.path -eq $webZip) { 'web' } else { 'windows' }
        $dest = Join-Path $WorkRoot ("extract\{0}" -f $platform)
        if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }
        New-Item -ItemType Directory -Path $dest -Force | Out-Null
        Expand-Archive -LiteralPath $pkg.path -DestinationPath $dest -Force
        $files = @(Get-ChildItem -LiteralPath $dest -Recurse -File)
        $missing = @()
        if ($platform -eq 'web' -and -not (Test-Path -LiteralPath (Join-Path $dest 'index.html'))) { $missing += 'index.html' }
        if ($platform -eq 'windows' -and -not (Test-Path -LiteralPath (Join-Path $dest 'MundoMomoi.exe'))) { $missing += 'MundoMomoi.exe' }
        if ($missing.Count -gt 0) { throw "$platform`: extracción sin $($missing -join ', ')" }
        $mismatch = @()
        foreach ($f in $files) {
            $relName = $f.FullName.Substring($dest.Length + 1) -replace '\\', '/'
            if ($relName -eq 'LEEME.txt') { continue }
            $source = Join-Path $ReleaseRoot ($relName -replace '/', '\')
            if (-not (Test-Path -LiteralPath $source)) { continue }
            if ((Get-Sha256 $f.FullName) -ne (Get-Sha256 $source)) { $mismatch += $relName }
        }
        if ($mismatch.Count -gt 0) { throw "$platform`: archivos extraídos no coinciden: $($mismatch -join ', ')" }
        $extract[$platform] = [ordered]@{ dir = $dest; files = $files.Count; mismatches = 0 }
        Write-Output ('EXTRACT OK {0}: {1} archivos' -f $platform, $files.Count)
    }
}

# --- PACKAGES.json ----------------------------------------------------------
$packages = [ordered]@{
    schema          = 1
    generated_at    = (Get-Date).ToString('yyyy-MM-ddTHH:mm:sszzz')
    label           = $Label
    source_commit   = $manifest.commit
    source_branch   = $manifest.branch
    source_subject  = $manifest.commit_subject
    release_root    = $ReleaseRoot
    uploaded        = $false
    packages        = @(
        [ordered]@{
            platform = 'web'
            path     = [System.IO.Path]::GetFileName($webZip)
            bytes    = $webPkg.bytes
            sha256   = $webPkg.sha256
            entries  = $webPkg.entries
            entry_names = @($webPkg.names)
        },
        [ordered]@{
            platform = 'windows'
            path     = [System.IO.Path]::GetFileName($winZip)
            bytes    = $winPkg.bytes
            sha256   = $winPkg.sha256
            entries  = $winPkg.entries
            entry_names = @($winPkg.names)
        }
    )
    extract_check   = $extract
}
($packages | ConvertTo-Json -Depth 8) | Set-Content -LiteralPath $packagesPath -Encoding UTF8
Write-Output ('PACKAGES: {0}' -f $packagesPath)

# --- Resumen -----------------------------------------------------------------
Write-Output ('WEB ZIP: {0} ({1}) {2} archivos' -f $webPkg.sha256.Substring(0, 12), (Format-Bytes $webPkg.bytes), $webPkg.entries)
Write-Output ('WIN ZIP: {0} ({1}) {2} archivos' -f $winPkg.sha256.Substring(0, 12), (Format-Bytes $winPkg.bytes), $winPkg.entries)
Write-Output 'RESULT | PASS | release package'
exit 0
