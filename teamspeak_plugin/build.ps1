[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Sdk,
    [Parameter(Mandatory)] [string] $JsonInclude,
    [Parameter(Mandatory)] [string] $Output,
    [string] $Zig = "zig"
)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath (Join-Path $Sdk 'include/ts3_functions.h') -PathType Leaf)) {
    throw 'Set -Sdk to the TeamSpeak 3 Client Plugin SDK API 26 directory.'
}
if (-not (Test-Path -LiteralPath (Join-Path $JsonInclude 'json.hpp') -PathType Leaf)) {
    throw 'Set -JsonInclude to the directory containing nlohmann/json.hpp.'
}

$root = Split-Path -Parent $PSScriptRoot
$manifest = Get-Content -LiteralPath (Join-Path $root 'sky_voice/fxmanifest.lua') -Raw
$releaseVersion = [regex]::Match($manifest, '(?m)^version "([0-9]+[.][0-9]+[.][0-9]+)"').Groups[1].Value
if (-not $releaseVersion) { throw 'Set the release version in sky_voice/fxmanifest.lua.' }
$destination = New-Item -ItemType Directory -Path $Output -Force
$buildName = "sky_voice-$([guid]::NewGuid().ToString('N'))"
$buildDir = New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) $buildName)
$dll = Join-Path $buildDir.FullName 'sky_voice_win64.dll'
$installer = Join-Path $buildDir.FullName 'sky_voice_update.exe'

try {
    $compilerArgs = @(
        'c++', '-std=c++20', '-fexperimental-library', '-target', 'x86_64-windows-gnu', '-shared', '-O2', '-s'
        '-DWIN32_LEAN_AND_MEAN', '-DNOMINMAX', ('-DSKY_VOICE_VERSION=' + $releaseVersion), '-I', (Join-Path $Sdk 'include'), '-I', $JsonInclude
        (Join-Path $PSScriptRoot 'plugin/plugin.cpp'), '-o', $dll, '-lws2_32', '-lbcrypt', '-lcrypt32', '-luser32', '-lgdi32', '-lshell32', '-lwinhttp'
    )
    & $Zig @compilerArgs
    if ($LASTEXITCODE -ne 0) { throw 'Win64 plugin compilation failed.' }

    $installerArgs = @(
        'c++', '-std=c++20', '-target', 'x86_64-windows-gnu', '-Wl,--subsystem,windows', '-municode', '-O2', '-s'
        '-DWIN32_LEAN_AND_MEAN', '-DNOMINMAX'
        (Join-Path $PSScriptRoot 'update_installer.cpp'), '-o', $installer, '-lrstrtmgr', '-luser32', '-lshell32'
    )
    & $Zig @installerArgs
    if ($LASTEXITCODE -ne 0) { throw 'Win64 update installer compilation failed.' }

    $header = [IO.BinaryReader]::new([IO.File]::OpenRead($dll))
    try {
        if ($header.ReadUInt16() -ne 0x5A4D) { throw 'Compiler output is not a Windows binary.' }
        $header.BaseStream.Position = 0x3C
        $offset = $header.ReadUInt32()
        if ($offset -gt $header.BaseStream.Length - 24) { throw 'Invalid plugin header.' }
        $header.BaseStream.Position = $offset
        if ($header.ReadUInt32() -ne 0x4550 -or $header.ReadUInt16() -ne 0x8664) {
            throw 'The TeamSpeak plugin must target Windows x64.'
        }
        $header.BaseStream.Position = $offset + 22
        if (($header.ReadUInt16() -band 0x2000) -eq 0) { throw 'Compiler output is not a DLL.' }
    } finally {
        $header.Dispose()
    }

    $package = Join-Path $destination.FullName 'sky_voice.ts3_plugin'
    $stream = [IO.File]::Open($package, [IO.FileMode]::Create)
    try {
        $archive = [IO.Compression.ZipArchive]::new($stream, [IO.Compression.ZipArchiveMode]::Create, $true)
        try {
            $entries = @{
                'plugins/sky_voice_win64.dll' = $dll
                'plugins/sky_voice_win64/sky_voice_update.exe' = $installer
                'plugins/sky_voice_win64/menu.png' = (Join-Path $PSScriptRoot 'assets/menu.png')
                'plugins/sky_voice_win64/menu-light.png' = (Join-Path $PSScriptRoot 'assets/menu-light.png')
                'LICENSE' = (Join-Path $root 'LICENSE')
                'NOTICE' = (Join-Path $PSScriptRoot 'NOTICE')
            }
            $metadata = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'package.ini')).Replace('@version@', $releaseVersion)
            $writer = [IO.StreamWriter]::new($archive.CreateEntry('package.ini').Open())
            try { $writer.Write($metadata) } finally { $writer.Dispose() }

            foreach ($name in $entries.Keys | Sort-Object) {
                [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $entries[$name], $name) | Out-Null
            }
        } finally {
            $archive.Dispose()
        }
    } finally {
        $stream.Dispose()
    }
    Get-Item -LiteralPath $package
} finally {
    foreach ($name in @('sky_voice_win64.dll', 'sky_voice_win64.pdb', 'plugin.lib', 'sky_voice_update.exe', 'sky_voice_update.pdb')) {
        $file = Join-Path $buildDir.FullName $name
        if (Test-Path -LiteralPath $file -PathType Leaf) { Remove-Item -LiteralPath $file }
    }
    if (Get-ChildItem -LiteralPath $buildDir.FullName -Force) {
        Write-Warning "Build files remain in $($buildDir.FullName)."
    } else {
        Remove-Item -LiteralPath $buildDir.FullName
    }
}
