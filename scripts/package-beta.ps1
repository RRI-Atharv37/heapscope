# Builds the release CLI and capture DLL and packs heapscope-<version>.zip into build\dist:
# heapscope.exe, heapscope_capture.dll, demo\ (leak-demo.exe + .pdb), include\, docs\, README.md,
# CHANGELOG.md, LICENSE, THIRD-PARTY-NOTICES.txt.
# The demo comes from the CMake samples, which must be built first (RelWithDebInfo):
#   cmake -S samples -B build/samples; cmake --build build/samples --config RelWithDebInfo
# It is looked for in $env:HEAPSCOPE_SAMPLES, build\samples-RelWithDebInfo (Ninja) and
# build\samples\RelWithDebInfo, and the packed CLI is checked against it before zipping.
# Prints the SHA-256 that goes into the CI templates (HEAPSCOPE_SHA256).
#   pwsh scripts\package-beta.ps1 [-Version 0.1.0-beta]
param([string]$Version = '0.1.0-beta')
$ErrorActionPreference = 'Continue'
$root = Split-Path $PSScriptRoot -Parent
Push-Location $root
try {
    cargo build --release --workspace --locked
    if ($LASTEXITCODE -ne 0) { throw 'cargo build failed' }
    $bin = Join-Path $root 'target\x86_64-pc-windows-msvc\release'
    if (-not (Test-Path (Join-Path $bin 'heapscope.exe'))) { $bin = Join-Path $root 'target\release' }

    $sampleDirs = @()
    if ($env:HEAPSCOPE_SAMPLES) { $sampleDirs += $env:HEAPSCOPE_SAMPLES }
    $sampleDirs += (Join-Path $root 'build\samples-RelWithDebInfo'), (Join-Path $root 'build\samples\RelWithDebInfo')
    $demoDir = $sampleDirs | Where-Object { Test-Path (Join-Path $_ 'leak-demo.exe') } | Select-Object -First 1
    if (-not $demoDir) { throw "leak-demo.exe not found in: $($sampleDirs -join ', '). Build the samples first (RelWithDebInfo)." }

    $stage = Join-Path $root "build\dist\heapscope-$Version"
    Remove-Item -Recurse -Force $stage -ErrorAction SilentlyContinue
    New-Item -ItemType Directory -Path $stage | Out-Null
    Copy-Item (Join-Path $bin 'heapscope.exe'), (Join-Path $bin 'heapscope_capture.dll') $stage
    New-Item -ItemType Directory -Path (Join-Path $stage 'demo') | Out-Null
    Copy-Item (Join-Path $demoDir 'leak-demo.exe'), (Join-Path $demoDir 'leak-demo.pdb') (Join-Path $stage 'demo')
    Copy-Item -Recurse include, docs $stage
    Copy-Item README.md, CHANGELOG.md, LICENSE, THIRD-PARTY-NOTICES.txt $stage

    # The quick start's first step, run on copies of the staged files (a just-run file can stay
    # locked for a moment, e.g. by an antivirus scan, and Compress-Archive then fails on it): the
    # demo's two leak sites must be named.
    $smoke = Join-Path ([IO.Path]::GetTempPath()) "heapscope-package-smoke-$PID"
    New-Item -ItemType Directory -Force -Path $smoke | Out-Null
    try {
        Copy-Item (Join-Path $stage 'heapscope.exe'), (Join-Path $stage 'heapscope_capture.dll') $smoke
        Copy-Item -Recurse (Join-Path $stage 'demo') $smoke
        $trace = Join-Path $smoke 'leak.hstrace'
        & (Join-Path $smoke 'heapscope.exe') run -o $trace -- (Join-Path $smoke 'demo\leak-demo.exe')
        if ($LASTEXITCODE -ne 0) { throw "heapscope run on the demo failed ($LASTEXITCODE)" }
        $analysis = (& (Join-Path $smoke 'heapscope.exe') analyze $trace) -join "`n"
        if ($LASTEXITCODE -ne 0) { throw "heapscope analyze on the demo failed ($LASTEXITCODE)" }
        foreach ($site in 'leak_site_a', 'leak_site_b') {
            if ($analysis -notmatch $site) { throw "the demo analysis does not name $site`n$analysis" }
        }
    }
    finally { Remove-Item -Recurse -Force $smoke -ErrorAction SilentlyContinue }

    $zip = Join-Path $root "build\dist\heapscope-$Version.zip"
    Remove-Item $zip -ErrorAction SilentlyContinue
    Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip
    # The zip must carry the licence files the third-party code requires, and the quick start's demo.
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [System.IO.Compression.ZipFile]::OpenRead($zip)
    try { $entries = $archive.Entries | ForEach-Object { $_.FullName -replace '\\', '/' } } finally { $archive.Dispose() }
    foreach ($required in 'THIRD-PARTY-NOTICES.txt', 'LICENSE', 'heapscope.exe', 'heapscope_capture.dll', 'demo/leak-demo.exe', 'demo/leak-demo.pdb') {
        if ($entries -notcontains $required) { throw "$zip does not contain $required" }
    }
    "{0}  {1}" -f (Get-FileHash $zip -Algorithm SHA256).Hash, $zip
}
finally { Pop-Location }
