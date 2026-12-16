# Quraish (2005) – Windows 10/11 fix kit

Makes **Quraish**, the 2005 real-time strategy game by Afkar Media, install and play on modern Windows.
Tested on Windows 11 with an AMD Radeon RX 9070 XT and a Ryzen 7 9800X3D.

**No game files are included.** You need your own copy of Quraish, in any of these forms:
- the disc files (a folder with `Quraish.msi`, `Quraish.cab`, `Quraish1.cab`)
- the disc as an `.iso` file, or a `.zip` of the disc
- an already-installed Quraish folder (with `Quraish.exe` and a `Database` folder)

The installer looks in the folder next to the kit, your Downloads and your Desktop.

## Install

1. Extract this kit anywhere, for example next to your Quraish files.
2. Double-click **`Install.bat`** and click **Yes** when Windows asks for administrator rights.
   - If it can't find the game, open PowerShell in the kit folder and run
     `.\Install-QuraishFix.ps1 -DiscFolder "C:\path\to\Quraish"` (a folder, `.iso` or `.zip`)
3. Play with **Play Quraish (English)** on your desktop.

The game installs to `C:\Games\Quraish`. The installer needs internet once to download dgVoodoo2.

## What it fixes

| Problem | Fix |
|---|---|
| Double-clicking `Quraish.exe` does nothing | The game needs secret start arguments (`eng ABDWESRODHAS`); the launchers add them |
| 2005 installer fails on Windows 11 | Unpacks the MSI directly and skips the old DirectX installer |
| Crashes when starting the game or a battle | Launcher runs it on one CPU core (timing bug on fast CPUs) |
| Crash loading battles / on summary screen | 3 small patches to `Quraish.exe` – see [PATCHES.md](PATCHES.md) |
| Wrong colours, crashes on 10-bit / HDR screens | dgVoodoo2 reports a normal 32-bit desktop and draws through DirectX 11 |
| Soldiers drawn as solid red/blue | Team-colour blend changed from `BlendTextureAlphaPM` to `BlendTextureAlpha` |
| Two mouse cursors, dotted picture | dgVoodoo2 cursor hook on, dithering off |

Originals are kept as `Quraish.exe.original` and `Database\QurGraphics_BasicStates.fx.original`.

## If it crashes

Run **`Crash report.bat`** in `C:\Games\Quraish`. It writes `crash.txt` with the crash location from Windows' error log.

## Credits

- Quraish © Afkar Media, 2005
- [dgVoodoo2](https://github.com/dege-diosg/dgVoodoo2) by Dege – downloaded by the installer, not included here
