# Kali NetHunter Pro Installation on Poco F1

A step-by-step Windows 11 guide for installing Kali NetHunter Pro on the Xiaomi Poco F1 (`beryllium`, Snapdragon 845), from bootloader unlock through SSH access.

This guide is written for people who want one complete reference instead of jumping between Xiaomi, Android, and Kali docs.

## Quick Start

If you already understand the risks and just want the short version, this is the clean path:

1. Enable `OEM unlocking` and `USB debugging` on the phone.
2. Bind your Mi account in `Mi Unlock status`.
3. Use Mi Unlock on Windows until the bootloader reports:
   - `Device unlocked: true`
   - `unlocked: yes`
4. Fix Windows fastboot detection if needed.
5. Download and verify the official `kali-nethunterpro-2026.1-sdm845.tar.xz` archive.
6. Extract it.
7. Identify the correct Poco F1 panel variant.
8. Flash:

```powershell
$adb='C:\Users\gowda\AppData\Local\Android\Sdk\platform-tools\adb.exe'
$fb='C:\Users\gowda\AppData\Local\Android\Sdk\platform-tools\fastboot.exe'
$rootfs='C:\Users\gowda\Downloads\nhpro-sdm845\nethunterpro-20260320-sdm845-phosh.rootfs.img'
$boot='C:\Users\gowda\Downloads\nhpro-sdm845\nethunterpro-20260320-sdm845-phosh.boot-beryllium-tianma.img'

& $adb reboot bootloader
& $fb flash userdata $rootfs
& $fb flash boot $boot
& $fb erase dtbo
& $fb reboot
```

9. Boot into Kali and log in with:
   - user: `kali`
   - password: `1234`
10. Enable SSH:

```bash
sudo systemctl enable --now ssh
ip -br a
```

11. Connect from Windows:

```powershell
ssh kali@<phone-ip>
```

If any of those steps fail, continue through the detailed sections below in order.

## What This Repo Contains

- A full end-to-end Windows 11 guide
- The USB fastboot registry fix used to solve missing fastboot detection
- A PowerShell watcher script to observe Windows fastboot enumeration
- The exact Poco F1-specific panel selection logic used during a real installation
- Recovery guidance for returning to stock Android

## Important Warning

Kali NetHunter Pro is not the normal Android NetHunter app workflow.

NetHunter Pro installs a pure Kali Linux system image to the phone. On Poco F1, this means you are not just "adding Kali" to Android. You are replacing the normal Android boot path with a Kali boot image and a Kali root filesystem.

Before you continue:

- Unlocking the bootloader wipes the phone.
- Flashing NetHunter Pro replaces the current user data partition.
- Choosing the wrong `boot-beryllium-*.img` can cause broken touch or a failed boot.
- Back up anything important first.

## Target Device

This guide is for:

- Device: Xiaomi Poco F1
- Codename: `beryllium`
- Chipset: Snapdragon 845 / SDM845
- Host OS: Windows 11
- Kali package used here: `kali-nethunterpro-2026.1-sdm845.tar.xz`

Official Kali references:

- [NetHunter Pro docs](https://www.kali.org/docs/nethunter-pro/)
- [Poco F1 SDM845 OTG notes](https://www.kali.org/docs/nethunter-pro/enable-otg-sdm845/)
- [NetHunter Pro downloads](https://kali.download/nethunterpro-images/current/)
- [SHA256SUMS](https://kali.download/nethunterpro-images/current/SHA256SUMS)

## What You Need

On the Windows PC:

- Windows 11
- USB data cable
- Android platform-tools
- GitHub account if you want to publish your notes or scripts
- Mi Unlock tool

On the phone:

- Battery charged
- Mi account signed in
- Internet access on the phone during the unlock-account-binding step

## Install Platform-Tools

If you already have platform-tools, confirm they exist:

```powershell
cd C:\Users\gowda\AppData\Local\Android\Sdk\platform-tools
.\adb.exe version
.\fastboot.exe --version
```

Important PowerShell note:

PowerShell does not run programs in the current folder unless you prefix them with `.\`.

Use:

```powershell
.\adb.exe devices -l
.\fastboot.exe devices
```

Do not use:

```powershell
adb devices -l
fastboot devices
```

unless your PATH is already configured.

## Step 1: Prepare the Phone for Unlock

Boot Android normally and enable the usual Xiaomi unlock prerequisites.

### Enable Developer Options

1. Open `Settings`
2. Go to `About phone`
3. Tap `MIUI version` repeatedly until developer mode is enabled

### Enable Required Toggles

Go to:

`Settings` -> `Additional settings` -> `Developer options`

Enable:

- `OEM unlocking`
- `USB debugging`

### Bind the Mi Account to the Device

Still in Developer options:

1. Open `Mi Unlock status`
2. Add or bind the current Mi account to the device

If this step fails:

- Make sure the phone has mobile data or internet access
- Make sure the same Mi account will be used in Mi Unlock on the PC
- Try again after disabling VPNs or private DNS if Xiaomi account checks fail

## Step 2: Unlock the Bootloader

Use Xiaomi's official Mi Unlock flow:

- [Official unlock page](https://en.miui.com/unlock/download_en.html)

If you already downloaded the tool, run it from Windows:

```text
miflash_unlock.exe
```

Example local path:

- `C:\Users\gowda\Downloads\miflash_unlock_en_7.6.727.43\miflash_unlock.exe`

### Enter Fastboot Mode

From Android:

```powershell
cd C:\Users\gowda\AppData\Local\Android\Sdk\platform-tools
.\adb.exe reboot bootloader
```

Or manually:

- Power off the phone
- Hold `Volume Down + Power`

You want the normal `FASTBOOT` bunny screen.

### Verify Fastboot

```powershell
.\fastboot.exe devices
.\fastboot.exe oem device-info
```

Expected after a successful unlock:

```text
Device unlocked: true
Device critical unlocked: true
unlocked: yes
```

### Common Unlock Problems

#### Mi Unlock says "Not connected to phone"

Try:

- Confirm the phone is on the `FASTBOOT` screen
- Use a direct USB port, not a hub
- Try another cable
- Confirm Windows sees the device as `Android Bootloader Interface`

#### Mi Unlock says you must wait

This is a Xiaomi-side waiting period. There is no clean technical bypass in the official flow. Keep the same Mi account on the phone and repeat after the countdown finishes.

## Step 3: Fix Fastboot Detection on Windows 11

This was the main blocker in the real install that produced this guide.

Symptoms:

- `adb devices` sees the phone in Android
- `fastboot devices` shows nothing
- Mi Unlock says "Not connected to phone"
- Device Manager does not show a fastboot device correctly

### Confirm Normal Android Detection

```powershell
cd C:\Users\gowda\AppData\Local\Android\Sdk\platform-tools
.\adb.exe kill-server
.\adb.exe start-server
.\adb.exe devices -l
```

If Android mode is visible but fastboot is not, the issue is usually a Windows USB/driver handoff problem, not a bad phone cable alone.

### Confirm Fastboot Detection

```powershell
.\adb.exe reboot bootloader
.\fastboot.exe devices
```

### Manual Driver Fix

On Windows, the phone should appear as:

- `Android Bootloader Interface`

If it appears as `Unknown device`, manually bind the Xiaomi fastboot driver in Device Manager.

### Disable USB Selective Suspend

This avoids Windows suspending the USB port during the Android -> fastboot switch.

```powershell
powercfg /SETACVALUEINDEX SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0
powercfg /SETDCVALUEINDEX SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0
powercfg /SETACTIVE SCHEME_CURRENT
```

### Apply the USB Registry Compatibility Fix

This repo includes a helper file:

- [helpers/fastboot-usb-fix.reg](helpers/fastboot-usb-fix.reg)

Run PowerShell as Administrator and import it:

```powershell
reg import ".\helpers\fastboot-usb-fix.reg"
```

Then reboot Windows and test again:

```powershell
cd C:\Users\gowda\AppData\Local\Android\Sdk\platform-tools
.\adb.exe reboot bootloader
.\fastboot.exe devices
```

### Watch Fastboot Detection Live

This repo includes:

- [helpers/watch-fastboot.ps1](helpers/watch-fastboot.ps1)

Run it while connecting the phone in fastboot mode:

```powershell
powershell -ExecutionPolicy Bypass -File ".\helpers\watch-fastboot.ps1"
```

If it shows:

- `Android Bootloader Interface` -> good
- `QUSB_BULK` or `Qualcomm HS-USB QDLoader 9008` -> stop; the phone is in EDL/emergency mode, not normal fastboot

## Step 4: Download and Verify NetHunter Pro

Download the official SDM845 NetHunter Pro archive from Kali:

- [Current NetHunter Pro builds](https://kali.download/nethunterpro-images/current/)

For this install, the archive used was:

```text
kali-nethunterpro-2026.1-sdm845.tar.xz
```

Verify checksum on Windows:

```powershell
Get-FileHash "C:\Users\gowda\Downloads\kali-nethunterpro-2026.1-sdm845.tar.xz" -Algorithm SHA256
```

Compare the result to Kali's official [SHA256SUMS](https://kali.download/nethunterpro-images/current/SHA256SUMS).

## Step 5: Extract the Archive

Windows 11 includes `tar.exe`, so extraction is simple:

```powershell
mkdir C:\Users\gowda\Downloads\nhpro-sdm845 -Force
tar -xf "C:\Users\gowda\Downloads\kali-nethunterpro-2026.1-sdm845.tar.xz" -C "C:\Users\gowda\Downloads\nhpro-sdm845"
Get-ChildItem "C:\Users\gowda\Downloads\nhpro-sdm845"
```

You should see:

- one `*.rootfs.img`
- multiple `boot-beryllium-*.img` files

Example:

```text
nethunterpro-20260320-sdm845-phosh.rootfs.img
nethunterpro-20260320-sdm845-phosh.boot-beryllium-ebbg.img
nethunterpro-20260320-sdm845-phosh.boot-beryllium-ebbgnt.img
nethunterpro-20260320-sdm845-phosh.boot-beryllium-tianma.img
nethunterpro-20260320-sdm845-phosh.boot-beryllium-tianmaft.img
```

## Step 6: Identify the Correct Poco F1 Boot Image

Do not guess the `boot-beryllium-*.img`.

Stock Android may block:

```bash
cat /proc/cmdline
```

If that happens, use properties and input device names instead.

### Example Detection

```powershell
cd C:\Users\gowda\AppData\Local\Android\Sdk\platform-tools
.\adb.exe devices -l
.\adb.exe shell getprop | findstr /i "panel tianma ebbg lcd touch"
.\adb.exe shell getevent -lp | findstr /i "touch focaltech novatek goodix synaptics fts nvt"
```

For the device used in this guide, the outputs showed:

```text
[sys.panel.display]: [TIANMA]
name: "NVTCapacitiveTouchScreen"
```

That installation used:

```text
nethunterpro-20260320-sdm845-phosh.boot-beryllium-tianma.img
```

If your panel information differs, stop and verify against the current Kali Poco F1 notes before flashing.

## Step 7: Flash NetHunter Pro

Once the bootloader is unlocked and the correct `boot-beryllium` image is selected:

```powershell
$adb='C:\Users\gowda\AppData\Local\Android\Sdk\platform-tools\adb.exe'
$fb='C:\Users\gowda\AppData\Local\Android\Sdk\platform-tools\fastboot.exe'
$rootfs='C:\Users\gowda\Downloads\nhpro-sdm845\nethunterpro-20260320-sdm845-phosh.rootfs.img'
$boot='C:\Users\gowda\Downloads\nhpro-sdm845\nethunterpro-20260320-sdm845-phosh.boot-beryllium-tianma.img'

& $adb reboot bootloader
& $fb devices
& $fb flash userdata $rootfs
& $fb flash boot $boot
& $fb erase dtbo
& $fb reboot
```

### What These Commands Do

- `flash userdata` writes the Kali root filesystem
- `flash boot` writes the Poco F1-specific NetHunter Pro boot image
- `erase dtbo` follows Kali's SDM845 guidance for this device class
- `reboot` starts the Kali system

### Common Flashing Problems

#### `adb devices` is empty but `fastboot devices` works

That is normal if the phone is already in fastboot mode. `adb` is for Android; `fastboot` is for the bootloader.

#### `< waiting for any device >`

Check:

- The phone is on the `FASTBOOT` bunny screen
- The cable supports data
- You are using a direct USB port
- Windows still sees `Android Bootloader Interface`

#### Flash succeeds but touch does not work

This usually means the wrong `boot-beryllium-*.img` was used. Reboot to fastboot and flash the correct panel-specific boot image.

## Step 8: First Boot into Kali

First boot can take several minutes.

If boot is successful, you should eventually reach the Kali/Phosh environment.

Default credentials from Kali's NetHunter Pro docs:

- user: `kali`
- password: `1234`

Change the password immediately:

```bash
passwd
```

Update the system:

```bash
sudo apt update
sudo apt full-upgrade -y
```

## Step 9: Connect by SSH from Windows

SSH is the easiest way to control NetHunter Pro efficiently from the PC.

### Enable SSH on the Phone

Open the terminal on the phone and run:

```bash
sudo systemctl enable --now ssh
ip -br a
```

Find the Wi-Fi IP address, for example:

```text
10.65.7.59/24
```

### Connect from Windows

From PowerShell:

```powershell
ssh kali@10.65.7.59
```

If prompted:

- type `yes` to trust the host
- enter the password

### Optional SSH Alias

Create:

- `C:\Users\gowda\.ssh\config`

Add:

```sshconfig
Host poco
    HostName 10.65.7.59
    User kali
```

Then connect with:

```powershell
ssh poco
```

## Step 10: Install Basic Tools

The safest phone-friendly baseline is a smaller set first, not a giant desktop/toolchain install.

Recommended starter set:

```bash
sudo apt update
sudo apt install -y kali-system-cli kali-nethunter-core tmux htop git curl wget vim jq net-tools iproute2 dnsutils usbutils pciutils unzip zip p7zip-full python3 python3-pip python3-venv openssh-server nmap tcpdump netcat-openbsd ffuf gobuster sqlmap
```

If you later want heavier packages, install them separately:

```bash
sudo apt install -y masscan hydra john responder impacket-scripts netexec bettercap
```

Avoid dropping huge packages into the first install unless you really need them.

## Package Installation Problem That Actually Happened

During the original setup behind this guide, a long unattended `apt install` got stuck because `wireshark-common` opened an interactive prompt:

```text
Should non-superusers be able to capture packets?
```

That blocked the package run for a long time.

### How to Avoid It

1. Do not install `tshark` in the very first batch unless you want to handle the prompt.
2. Use smaller install batches.
3. Prefer `tcpdump` first for packet capture.

If package management gets stuck:

```bash
sudo dpkg --configure -a
sudo apt -f install
```

## Step 11: Roll Back to Stock Android

If you want to leave NetHunter Pro and go back to a normal Android system, the safest path is flashing a full Poco F1 fastboot ROM.

### What You Need

- A Poco F1 (`beryllium`) fastboot ROM, not a recovery ZIP
- Xiaomi MiFlash on Windows, or the included fastboot flash scripts from the extracted ROM
- Bootloader still unlocked

Example ROM folder layout:

```text
beryllium_global_images_V12.0.3.0.QEJMIXM_20201227.0000.00_10.0_global_f4a9dbd1d3
```

### Recommended Safe Restore Path

1. Download the correct Poco F1 fastboot ROM for your region/build.
2. Extract it on Windows.
3. Boot the phone into fastboot.
4. Use MiFlash or the ROM's own flashing scripts to restore Android.

### Restore with MiFlash

1. Open MiFlash as Administrator.
2. Select the extracted Poco F1 fastboot ROM folder.
3. Put the phone in fastboot mode and connect it.
4. Click `refresh` and confirm the phone appears.
5. At the bottom, choose:
   - `clean all`

Do not choose `clean all and lock` unless you are fully back on stock firmware and are certain every partition is stock.

6. Click `flash`.

### Restore with the ROM's Included Scripts

Some fastboot ROMs include scripts such as:

- `flash_all.bat`
- `flash_all_except_storage.bat`
- `flash_all_lock.bat`

If you use the ROM scripts, the safest choice is usually:

```text
flash_all.bat
```

Avoid:

```text
flash_all_lock.bat
```

unless you are intentionally returning to a fully stock, lock-safe Xiaomi state.

### Verify Android Restore

After Android boots:

- Complete setup
- Re-enable Developer options if needed
- Check that touch, display, Wi-Fi, and mobile network work normally

If you want to relock the bootloader afterward, do it only when:

- stock ROM is installed
- stock boot image is installed
- stock recovery/vendor partitions are installed
- the phone boots normally without modifications

Relocking on a modified or partially restored system can hard-break boot.

### Common Rollback Problems

#### MiFlash does not detect the phone

This is the same fastboot driver problem described earlier. Fix fastboot detection first, then retry MiFlash.

#### Phone boots but touch or display is broken after returning to Android

That usually means the restore was incomplete or the wrong package was used. Reflash the full correct `beryllium` fastboot ROM again.

#### Want Android and Kali both

NetHunter Pro is not the right path for dual use. If you want to keep Android and still use Kali tooling, consider standard Android NetHunter instead of NetHunter Pro.

## Troubleshooting

### Problem: `adb` or `fastboot` is "not recognized" in PowerShell

Use:

```powershell
.\adb.exe devices -l
.\fastboot.exe devices
```

### Problem: `adb shell cat /proc/cmdline` says `Permission denied`

That can happen on stock Android. Use `getprop` and input device names instead to identify the panel/touch variant.

### Problem: Mi Unlock sees nothing

Check:

- phone is in fastboot mode
- Windows driver is correct
- cable supports data
- no flaky hub/adapter

### Problem: `fastboot devices` shows nothing

Try:

- another cable
- another USB port
- USB 2.0 path if possible
- import the provided registry fix
- disable USB selective suspend

### Problem: Phone shows a black screen with `press key to shutdown`

That can happen during a bad Windows fastboot handoff. The registry fix and USB suspend change in this guide were specifically used to solve that.

### Problem: SSH connection refused

On the phone:

```bash
sudo systemctl enable --now ssh
sudo systemctl status ssh
ip -br a
```

On Windows:

```powershell
ssh kali@<phone-ip>
```

## Helper Files in This Repo

- [helpers/fastboot-usb-fix.reg](helpers/fastboot-usb-fix.reg)
- [helpers/watch-fastboot.ps1](helpers/watch-fastboot.ps1)

These are convenience files for the Windows fastboot troubleshooting section.

## Final Sanity Checks

On Windows:

```powershell
cd C:\Users\gowda\AppData\Local\Android\Sdk\platform-tools
.\fastboot.exe devices
.\fastboot.exe oem device-info
```

Inside Kali:

```bash
whoami
uname -a
ip -br a
df -h /
systemctl status ssh
```

## Credits and References

- [Kali NetHunter Pro docs](https://www.kali.org/docs/nethunter-pro/)
- [Kali OTG notes for SDM845 devices](https://www.kali.org/docs/nethunter-pro/enable-otg-sdm845/)
- [Kali downloads](https://kali.download/nethunterpro-images/current/)
- [Kali SHA256SUMS](https://kali.download/nethunterpro-images/current/SHA256SUMS)
- [Xiaomi bootloader unlock page](https://en.miui.com/unlock/download_en.html)
