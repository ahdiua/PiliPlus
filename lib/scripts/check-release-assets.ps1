#Requires -Version 7.4

param(
    [Parameter(Mandatory)][string]$Directory,
    [Parameter(Mandatory)][ValidatePattern('^[a-f0-9]{40}$')][string]$Commit
)

$ErrorActionPreference = 'Stop'

function Assert-ArchiveContents([System.IO.FileInfo]$File, [string[]]$Required) {
    $archive = [System.IO.Compression.ZipFile]::OpenRead($File.FullName)
    try {
        $entries = @($archive.Entries | Where-Object Length -gt 0 |
            ForEach-Object { $_.FullName.Replace('\', '/') })
        foreach ($name in $Required) {
            if ($name -notin $entries) { throw "Missing $name in $($File.Name)" }
        }
    }
    finally {
        $archive.Dispose()
    }
}

$files = @(Get-ChildItem -LiteralPath $Directory -File)
if ($files.Count -ne 3 -or 0 -in $files.Length) {
    throw 'Expected three nonempty release packages.'
}
$apk = @($files | Where-Object Name -CLike 'PiliPlus_android_*_arm64-v8a.apk')
$short = $Commit.Substring(0, 9)
if ($apk.Count -ne 1 -or $apk[0].Name -cnotmatch "^PiliPlus_android_([0-9]+\.[0-9]+\.[0-9]+)-$short\+[0-9]+_arm64-v8a\.apk$") {
    throw "Expected one ARM64 APK built from $short."
}
$version = $Matches[1]
$setup = @($files | Where-Object Name -CLike "PiliPlus_windows_$version+*_x64_setup.exe")
if ($setup.Count -ne 1 -or $setup[0].Name -cnotmatch '\+[0-9]+_x64_setup\.exe$') {
    throw "Expected one Windows x64 installer for $version."
}
$zipName = $setup[0].Name -creplace '_setup\.exe$', '_portable.zip'
$portable = @($files | Where-Object Name -CEQ $zipName)
if ($portable.Count -ne 1) { throw "Missing matching portable archive $zipName." }

Assert-ArchiveContents $apk[0] @('AndroidManifest.xml', 'lib/arm64-v8a/libapp.so')
Assert-ArchiveContents $portable[0] @(
    'PiliPlus-Win/piliplus.exe', 'PiliPlus-Win/flutter_windows.dll', 'PiliPlus-Win/data/app.so'
)
$stream = $setup[0].OpenRead()
try {
    if ($stream.ReadByte() -ne 0x4D -or $stream.ReadByte() -ne 0x5A) {
        throw 'The Windows installer has no MZ header.'
    }
}
finally {
    $stream.Dispose()
}
$files | Select-Object Name, Length | Format-Table
