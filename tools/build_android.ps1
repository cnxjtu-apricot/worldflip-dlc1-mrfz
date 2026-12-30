# Run in a new PowerShell process. The release key is private to this Windows
# account and this DLC. Never use the base game's key or sign with a debug key.
param(
    [string]$Godot = $env:WF_GODOT,
    [string]$Sdk = "$env:LOCALAPPDATA\Android\Sdk",
    [string]$Jdk = $env:JAVA_HOME,
    [string]$OutputName = '',
    [string]$Templates = $env:WF_GODOT_TEMPLATES
)
$ErrorActionPreference = 'Stop'
$dlc = Split-Path -Parent $PSScriptRoot
$project = Join-Path $dlc 'game'
$build = Join-Path $dlc 'build'
if (!$Templates) {
    $Templates = Join-Path $env:APPDATA 'Godot\export_templates\4.6.3.stable'
    if (!(Test-Path -LiteralPath "$Templates\android_release.apk")) {
        $Templates = Join-Path $dlc '..\development\toolchains\godot-4.6.3'
    }
}
$Templates = (Resolve-Path -LiteralPath $Templates).ProviderPath
if (!$Godot) {
    $Godot = Join-Path $dlc '..\..\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64_console.exe'
    if (!(Test-Path -LiteralPath $Godot)) { $Godot = (Get-Command godot -CommandType Application).Source }
}
$Godot = (Resolve-Path -LiteralPath $Godot).ProviderPath
if (!$Jdk) { $Jdk = "$env:ProgramFiles\Android\Android Studio\jbr" }
$tools = Join-Path $Sdk 'build-tools\35.0.1'
foreach ($file in @("$tools\lib\apksigner.jar","$tools\aapt.exe","$Jdk\bin\java.exe","$Jdk\bin\keytool.exe","$Templates\android_debug.apk","$Templates\android_release.apk")) {
    if (!(Test-Path -LiteralPath $file -PathType Leaf)) { throw "Missing build dependency $file" }
}
$profileDir = Join-Path $env:TEMP ('saltwind-build-' + [guid]::NewGuid().ToString('N'))
$keyDir = Join-Path $env:LOCALAPPDATA 'SaltwindBeacon\signing'
$key = Join-Path $keyDir 'release.p12'
$secret = Join-Path $keyDir 'release.dpapi'
$aliasName = 'saltwind'
$utf8 = [Text.UTF8Encoding]::new($false)
$original = @{}
foreach ($name in @('JAVA_HOME','APPDATA','LOCALAPPDATA','GODOT_ANDROID_KEYSTORE_RELEASE_PATH','GODOT_ANDROID_KEYSTORE_RELEASE_USER','GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD')) {
    $original[$name] = [Environment]::GetEnvironmentVariable($name)
}
New-Item -ItemType Directory -Force -Path $build | Out-Null
Push-Location -LiteralPath $project
try {
    if ((Test-Path -LiteralPath $key) -ne (Test-Path -LiteralPath $secret)) {
        throw "Incomplete signing identity in $keyDir. Restore the original files before building."
    }
    if (!(Test-Path -LiteralPath $key)) {
        if (Get-ChildItem -LiteralPath $build -Filter '*.apk' -File) {
            throw "Existing release found. Restore its signing identity in $keyDir to preserve Android update compatibility."
        }
        New-Item -ItemType Directory -Force -Path $keyDir | Out-Null
        $random = [byte[]]::new(32)
        $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
        $rng.GetBytes($random)
        $rng.Dispose()
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = [Convert]::ToBase64String($random)
        $encrypted = ConvertTo-SecureString $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -AsPlainText -Force | ConvertFrom-SecureString
        [IO.File]::WriteAllText($secret,$encrypted,$utf8)
        & "$Jdk\bin\keytool.exe" -genkeypair -keystore $key -storetype PKCS12 -storepass:env GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -alias $aliasName -keyalg RSA -keysize 3072 -validity 10000 -dname 'CN=Saltwind Beacon' -noprompt
        if ($LASTEXITCODE) { throw "Key generation failed" }
    }
    $credential = [PSCredential]::new($aliasName,(ConvertTo-SecureString ([IO.File]::ReadAllText($secret))))
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $credential.GetNetworkCredential().Password
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $key
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $aliasName
    $env:JAVA_HOME = $Jdk
    $env:APPDATA = "$profileDir\roaming"
    $env:LOCALAPPDATA = "$profileDir\local"
    New-Item -ItemType Directory -Path "$env:APPDATA\Godot",$env:LOCALAPPDATA | Out-Null
    # This build uses its own editor profile, including the standard template path.
    $templateDir = Join-Path $env:APPDATA 'Godot\export_templates\4.6.3.stable'
    New-Item -ItemType Directory -Path $templateDir | Out-Null
    Copy-Item -LiteralPath "$Templates\android_debug.apk","$Templates\android_release.apk" -Destination $templateDir
    $editor = @('[gd_resource type="EditorSettings" format=3]','','[resource]',
        ('export/android/java_sdk_path = "' + $Jdk.Replace('\','/') + '"'),
        ('export/android/android_sdk_path = "' + $Sdk.Replace('\','/') + '"'))
    [IO.File]::WriteAllLines("$env:APPDATA\Godot\editor_settings-4.6.tres",$editor,$utf8)
    $preset = [IO.File]::ReadAllText("$project\export_presets.cfg").Split([string[]]@('[preset.1]'),[StringSplitOptions]::None)[1]
    $path = [regex]::Match($preset,'(?m)^export_path="([^"]+\.apk)"').Groups[1].Value
    if (!$path) { throw 'Missing APK path in Android preset' }
    $out = [IO.Path]::GetFullPath((Join-Path $project $path))
    if ($OutputName) {
        if ($OutputName.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or [IO.Path]::GetExtension($OutputName) -ne '.apk') {
            throw 'OutputName must be an APK file name without a directory.'
        }
        $out = Join-Path (Split-Path -Parent $out) $OutputName
        if (Test-Path -LiteralPath $out) { throw "Output file already exists: $out" }
    }
    $apk = "$profileDir\SaltwindBeacon.apk"
    function Invoke-SaltwindGodot([string]$step, [string[]]$arguments) {
        $log = "$profileDir\$step.log"
        Write-Output "Running $step ($log)"
        $process = Start-Process -FilePath $Godot -ArgumentList (@('--headless','--path','.') + $arguments) -WindowStyle Hidden -Wait -PassThru -RedirectStandardOutput $log -RedirectStandardError "$log.err"
        if ($process.ExitCode -ne 0 -or (Select-String -LiteralPath $log,"$log.err" -Pattern 'SCRIPT ERROR:|^ERROR:|Parse Error:')) {
            throw "Failed $step. See $log and $log.err"
        }
    }
    Invoke-SaltwindGodot 'import' @('--editor','--import','--quit')
    Invoke-SaltwindGodot 'assets' @('--script','../tools/asset_smoke.gd')
    Invoke-SaltwindGodot 'export' @('--export-release','"Saltwind Android"',('"' + $apk + '"'))
    & "$Jdk\bin\java.exe" -jar "$tools\lib\apksigner.jar" verify --verbose --print-certs $apk
    if ($LASTEXITCODE) { throw 'APK signature check failed' }
    $manifest = & "$tools\aapt.exe" dump badging $apk
    if ($LASTEXITCODE -or !($manifest -match "^package: name='org.worldflip.saltwindbeacon'") -or ($manifest -match 'application-debuggable')) { throw 'Unexpected APK identity or debug build' }
    $manifest | Select-String '^(package:|sdkVersion:|targetSdkVersion:|native-code:)'
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [IO.Compression.ZipFile]::OpenRead($apk)
    try {
        foreach ($entry in @('assets/main.gdc','assets/assets/roster.json','assets/battle/touch_map.gdc','assets/battle/battle.gdc','assets/ui/field_lesson.gdc','assets/ui/operator_scroll.gdc','assets/ui/touch_settings.gdc','assets/ui/phone_trim.gdc')) {
            if (!$archive.GetEntry($entry)) { throw "Missing APK resource $entry" }
        }
        if ($archive.Entries.FullName -match '^assets/checks/') { throw 'Test scripts included in release' }
    } finally { $archive.Dispose() }
    Copy-Item -LiteralPath $apk -Destination $out
    Get-FileHash -LiteralPath $out -Algorithm SHA256 | Format-List
} finally {
    Pop-Location
    foreach ($name in $original.Keys) { [Environment]::SetEnvironmentVariable($name,$original[$name]) }
}
