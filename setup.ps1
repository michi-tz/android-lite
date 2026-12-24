# One-time setup: Android SDK command-line tools + emulator + a lean Google Play AVD.
# Run:  powershell -ExecutionPolicy Bypass -File .\setup.ps1
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$Sdk     = Join-Path $env:LOCALAPPDATA 'Android\Sdk'
$AvdName = 'lite'
$Image   = 'system-images;android-34;google_apis_playstore;x86_64'
$RamMb   = 3072
$Cores   = 4

function Update-PathFromRegistry {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                [Environment]::GetEnvironmentVariable('Path', 'User')
}

# --- 1. Java (needed by sdkmanager) ---
if (-not (Get-Command java -ErrorAction SilentlyContinue)) {
    Write-Host 'Installing OpenJDK 17 via winget...'
    winget install --id Microsoft.OpenJDK.17 -e --accept-source-agreements --accept-package-agreements
    Update-PathFromRegistry
    if (-not (Get-Command java -ErrorAction SilentlyContinue)) {
        throw 'Java was installed but is not on PATH yet. Close this window, open a new PowerShell and run setup.ps1 again.'
    }
}

# --- 2. Command-line tools ---
$SdkManager = Join-Path $Sdk 'cmdline-tools\latest\bin\sdkmanager.bat'
$AvdManager = Join-Path $Sdk 'cmdline-tools\latest\bin\avdmanager.bat'
if (-not (Test-Path $SdkManager)) {
    $zipName = 'commandlinetools-win-13114758_latest.zip'   # fallback if the page lookup fails
    try {
        $page = Invoke-WebRequest -UseBasicParsing 'https://developer.android.com/studio'
        $m = [regex]::Match($page.Content, 'commandlinetools-win-\d+_latest\.zip')
        if ($m.Success) { $zipName = $m.Value }
    } catch { Write-Host 'Could not read the download page, using the fallback version.' }

    $zip = Join-Path $env:TEMP $zipName
    $tmp = Join-Path $env:TEMP 'android-cmdline-tools'
    Write-Host "Downloading $zipName ..."
    Invoke-WebRequest -UseBasicParsing "https://dl.google.com/android/repository/$zipName" -OutFile $zip
    if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
    Expand-Archive $zip -DestinationPath $tmp
    New-Item -ItemType Directory -Force (Join-Path $Sdk 'cmdline-tools') | Out-Null
    Move-Item (Join-Path $tmp 'cmdline-tools') (Join-Path $Sdk 'cmdline-tools\latest')
    Remove-Item $zip, $tmp -Recurse -Force
}

$env:ANDROID_HOME = $Sdk
[Environment]::SetEnvironmentVariable('ANDROID_HOME', $Sdk, 'User')

# Make Java use the Windows proxy settings and the Windows certificate store, like PowerShell does.
$env:JAVA_OPTS = '-Djava.net.useSystemProxies=true -Djavax.net.ssl.trustStoreType=Windows-ROOT -Djava.net.preferIPv4Stack=true'

# --- 3. Emulator, platform-tools, system image (you will be asked to accept Google's licences) ---
Write-Host 'Installing emulator and system image (about 2 GB download)...'
& $SdkManager 'platform-tools' 'emulator' $Image
if ($LASTEXITCODE -ne 0) { throw 'sdkmanager failed.' }

# --- 4. Create the AVD ---
$AvdDir = Join-Path $env:USERPROFILE ".android\avd\$AvdName.avd"
if (-not (Test-Path $AvdDir)) {
    'no' | & $AvdManager create avd -n $AvdName -k $Image -d pixel_6
    if ($LASTEXITCODE -ne 0) { throw 'avdmanager failed.' }
}

# --- 5. Lean hardware profile ---
$ini = Join-Path $AvdDir 'config.ini'
$settings = [ordered]@{
    'hw.ramSize'                 = "$RamMb"
    'hw.cpu.ncore'               = "$Cores"
    'hw.gpu.enabled'             = 'yes'
    'hw.gpu.mode'                = 'host'
    'hw.keyboard'                = 'yes'
    'hw.lcd.width'               = '720'
    'hw.lcd.height'              = '1600'
    'hw.lcd.density'             = '280'
    'hw.camera.back'             = 'none'
    'hw.camera.front'            = 'none'
    'hw.audioInput'              = 'no'
    'disk.dataPartition.size'    = '8G'
    'fastboot.forceFastBoot'     = 'yes'
    'fastboot.forceColdBoot'     = 'no'
    'showDeviceFrame'            = 'no'
}
$lines = @(Get-Content $ini)
foreach ($k in $settings.Keys) {
    $new = "$k=$($settings[$k])"
    $pattern = '^\s*' + [regex]::Escape($k) + '\s*='
    if ($lines -match $pattern) { $lines = $lines | ForEach-Object { if ($_ -match $pattern) { $new } else { $_ } } }
    else { $lines += $new }
}
Set-Content -Path $ini -Value $lines -Encoding ASCII

# --- 6. Acceleration check ---
Write-Host ''
Write-Host '--- Hardware acceleration check ---'
& (Join-Path $Sdk 'emulator\emulator.exe') -accel-check
Write-Host ''
Write-Host 'If the check above does not say acceleration is usable, run this in an ADMIN PowerShell and reboot:'
Write-Host '  Enable-WindowsOptionalFeature -Online -FeatureName HypervisorPlatform -All'
Write-Host ''
Write-Host 'Done. Start Android with:  powershell -ExecutionPolicy Bypass -File .\run-android.ps1'
