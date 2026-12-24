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

## Options of run-android.ps1

- `-Cold` - boot without loading the snapshot.
- `-Ram 4096`, `-Cores 6` - give the device more resources.
- `-SoftGpu` - software rendering. Use it if the screen turns black in embedded web pages (seen with Intel UHD graphics on the Google sign-in screen).
- `-HttpProxy http://127.0.0.1:8888` - tunnel all emulator TCP traffic through an HTTP proxy.

## Networks that inspect HTTPS (content filters, some antivirus products, corporate firewalls)

On such networks the emulator does not trust the inspecting certificate, so secure sites and Google sign-in fail inside Android with `NET::ERR_CERT_AUTHORITY_INVALID`. `setup.ps1` already makes the SDK tools use the Windows proxy settings and certificate store, so the installation itself works.

What worked for the emulator: an HTTP proxy outside the inspected network (for example tinyproxy on a server, reached through an SSH port forward to `127.0.0.1:8888`), configured inside Android. `10.0.2.2` is the host's loopback as seen from the emulator:

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" shell settings put global http_proxy 10.0.2.2:8888
```

To remove it:

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" shell settings put global http_proxy :0
```

The setting survives restarts. Apps that ignore the system proxy still go out directly. The `-HttpProxy` launcher option was tried against tinyproxy and failed with `ERR_CONNECTION_REFUSED`; the cause was not confirmed.

## Other notes

- A Google Workspace account may require a screen lock on the device (`DeviceManagementScreenlockRequired` in logcat) before sync and purchase confirmation work.
- Some apps and services refuse emulators or data-center IP addresses; that cannot be fixed from this side.
