# Launch the lean Android emulator.
# Options:  -Cold (ignore snapshot)  -Ram 4096  -Cores 6  -HttpProxy http://127.0.0.1:8118  -SoftGpu (software rendering)
param([switch]$Cold, [int]$Ram = 3072, [int]$Cores = 4, [string]$HttpProxy, [switch]$SoftGpu)
$ErrorActionPreference = 'Stop'

$Sdk = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
$Emu = Join-Path $Sdk 'emulator\emulator.exe'
$Adb = Join-Path $Sdk 'platform-tools\adb.exe'
if (-not (Test-Path $Emu)) { throw 'Emulator not found. Run setup.ps1 first.' }

if ((& $Adb devices) -match '^emulator-\d+\s+device') {
    Write-Host 'Android is already running.'
    return
}

$gpu = if ($SoftGpu) { 'swiftshader_indirect' } else { 'host' }
$emuArgs = @('-avd', 'lite', '-memory', $Ram, '-cores', $Cores, '-gpu', $gpu, '-no-boot-anim')
if ($Cold) { $emuArgs += '-no-snapshot-load' }
if ($HttpProxy) { $emuArgs += @('-http-proxy', $HttpProxy) }

Start-Process -FilePath $Emu -ArgumentList $emuArgs -WindowStyle Hidden
Write-Host 'Starting Android...'
& $Adb wait-for-device
Write-Host 'Android is up.'
