# android-lite

A lean Android emulator setup for Windows, built on Google's official emulator without installing Android Studio.

## Files

- `setup.ps1` - one-time setup: installs OpenJDK 17 (if missing), the Android command-line tools, the emulator and an Android 14 Google Play system image, then creates a lightweight virtual device named `lite` (3 GB RAM, 4 cores, 720x1600).
- `run-android.ps1` - starts the device from a snapshot. Options: `-Cold`, `-Ram 4096`, `-Cores 6`.

## Usage

```powershell
powershell -ExecutionPolicy Bypass -File .\setup.ps1
powershell -ExecutionPolicy Bypass -File .\run-android.ps1
```

## Requirements

Windows 10/11 with hardware virtualization. If the acceleration check at the end of setup fails, enable the Windows Hypervisor Platform (admin PowerShell, then reboot):

```powershell
Enable-WindowsOptionalFeature -Online -FeatureName HypervisorPlatform -All
```

## Known limitation

On networks that inspect HTTPS traffic with their own certificate (content filters, some antivirus products, corporate firewalls), the emulator does not trust that certificate, so secure sites and Google sign-in fail inside Android.
