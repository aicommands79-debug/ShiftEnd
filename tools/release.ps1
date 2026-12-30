param(
    [string]$Godot = "Godot_v4.7.2-stable_win64_console.exe",
    [switch]$AndroidOnly,
    [switch]$WindowsOnly
)
$ErrorActionPreference = 'Stop'
if ($AndroidOnly -and $WindowsOnly) { throw 'Choose one platform or omit both switches.' }
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
$destination = New-Item -ItemType Directory -Force -Path build/Ashfall
$version = (Select-String -Path project.godot -Pattern '^config/version="(\d+\.\d+\.\d+)"').Matches.Groups[1].Value
if (!$version -or !(Select-String -Path export_presets.cfg -SimpleMatch ('version/name="' + $version + '"'))) { throw 'Check project and Android versions.' }
$java = 'C:\Program Files\Eclipse Adoptium\jdk-17.0.21.9-hotspot'
if (-not (Test-Path -LiteralPath $java)) { $java = $env:JAVA_HOME }
function Export-ShiftPackage([string]$preset, [string]$name) {
    $path = Join-Path $destination.FullName "ShiftEnd-$version-$name"
    & $Godot --headless --path . --export-release $preset $path
    if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $path)) { throw "Failed export $preset" }
    & "$PSScriptRoot/check_package.ps1" -Path $path
    Get-FileHash -Algorithm SHA256 -LiteralPath $path | Format-List
}
if (!$AndroidOnly) { Export-ShiftPackage 'Windows Desktop' 'Windows-x64.exe' }
if ($WindowsOnly) { return }

# One signing identity per game. Keep key material outside this repository.
$folder = Join-Path $env:USERPROFILE '.android\ShiftEnd04-release'
$store = Join-Path $folder 'shiftend.p12'
$secret = Join-Path $folder 'signing.dpapi'
$aliasName = 'shiftend'
if (!(Test-Path -LiteralPath $folder)) {
    New-Item -ItemType Directory -Path $folder | Out-Null
    $sid = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    & icacls.exe $folder /inheritance:r /grant:r ("*" + $sid + ":(OI)(CI)F") | Out-Null
    if ($LASTEXITCODE) { throw 'Cannot protect the signing directory.' }
    $random = New-Object byte[] 32
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($random)
    $rng.Dispose()
    ConvertTo-SecureString -String ([Convert]::ToBase64String($random)) -AsPlainText -Force |
        ConvertFrom-SecureString | Set-Content -LiteralPath $secret
    $newKey = $true
}
$credential = [System.Management.Automation.PSCredential]::new($aliasName, (Get-Content -LiteralPath $secret | ConvertTo-SecureString))
try {
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $credential.GetNetworkCredential().Password
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $store
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $aliasName
    if ($newKey) {
        & "$java\bin\keytool.exe" -genkeypair -storetype PKCS12 -keystore $store -alias $aliasName -keyalg RSA -keysize 3072 -validity 10000 -dname "CN=Shift End" -storepass:env GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -keypass:env GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
        if ($LASTEXITCODE) { throw 'Failed to create signing key.' }
    }
    if (!(Test-Path -LiteralPath $store)) { throw 'Restore the original signing key before releasing an update.' }
    Export-ShiftPackage 'Android' 'Android.apk'
} finally {
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $null
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $null
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $null
}
