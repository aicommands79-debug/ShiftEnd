param([Parameter(Mandatory)][string]$Path)
# Read only the file index. Reject anything outside the game's asset roots.
$ErrorActionPreference = 'Stop'
if ($Path.EndsWith('.apk')) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($Path)
    try {
        $files = foreach ($entry in $zip.Entries) {
            if ($entry.FullName.StartsWith('assets/')) { $entry.FullName.Substring(7) }
        }
    } finally { $zip.Dispose() }
} else {
    $reader = [IO.BinaryReader]::new([IO.File]::OpenRead($Path))
    try {
        $stream = $reader.BaseStream
        $stream.Position = $stream.Length - 12
        $base = $stream.Length - $reader.ReadUInt64() - 12
        if ($reader.ReadUInt32() -ne 0x43504447) { throw 'Missing embedded PCK' }
        $stream.Position = $base
        if ($reader.ReadUInt32() -ne 0x43504447 -or $reader.ReadUInt32() -ne 4) { throw 'Unsupported PCK format' }
        $stream.Position = $base + 32
        $stream.Position = $base + $reader.ReadUInt64()
        $count = $reader.ReadUInt32()
        $files = for ($i = 0; $i -lt $count; $i++) {
            $size = $reader.ReadUInt32()
            if ($size -gt 4096) { throw 'Invalid PCK entry' }
            [Text.Encoding]::UTF8.GetString($reader.ReadBytes($size)).TrimEnd([char]0)
            $stream.Position += 36
        }
    } finally { $reader.Dispose() }
}
$unexpected = $files | Where-Object {
    $_ -notmatch '^((assets|ui|shaders|scripts|scenes|\.godot|dexopt)/|project\.binary$|_cl_$|assets\.sparsepck$)' -or
    ($_ -ne 'ui/strings.json' -and $_ -match '(KONUSMA|\.(json|md|log|dpapi|p12|jks|keystore|ps1)$|verify_hunters\.gd|export_credentials)') -or
    ($_ -like '*.txt' -and $_ -notmatch '^(assets/Godot-LICENSE|ui/fonts/[\w-]+-OFL)\.txt$')
}
if ($unexpected) { throw "Unexpected package files: $($unexpected -join ', ')" }
if ('ui/strings.json' -notin $files -or 'project.binary' -notin $files -or 'assets/Godot-LICENSE.txt' -notin $files -or ($files | Where-Object { $_ -like 'ui/fonts/*-OFL.txt' }).Count -ne 3) { throw 'Project or license files missing.' }
Write-Output "$($files.Count) game entries validated for $(Split-Path -Leaf $Path)"
