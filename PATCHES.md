# Quraish.exe patches

Original file: Quraish.exe v1.0, 2,387,968 bytes, SHA-256 `37a6a34f…d897da`.
Patched SHA-256: `373a052e…018f04`. `tools/Patch-QuraishExe.ps1` checks both.

| File offset | Address | Bytes | Why |
|---|---|---|---|
| 0x000230 | header | `00 0d` | Extend `.text` virtual size to cover a code cave in the section's padding |
| 0x07F0A0 | 0x47F0A0 | `mov eax,0x653190; nop; nop` | The map-loader copied the mission name with `strcpy`; when the name was blank the code passed NULL and crashed. Now copies an empty string. |
| 0x0AD418 / 0x0AD496 | 0x4AD418 / 0x4AD496 | `jmp 0x4AD593` via trampoline | Script parser read element `[-1]` of its token list when a marker wasn't found. Windows XP tolerated it; Windows 11 crashes. Now takes the "not found" path. |
| 0x0AD52C, 0x1D1C80 | 0x4AD52C, 0x5D1C80 | jump to guard | A script function sometimes returns a number with no value pointer. Guard substitutes 0.0 instead of reading NULL. |
