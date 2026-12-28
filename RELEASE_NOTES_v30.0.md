## MULTIPLEX PROFI TX 16 Master Edition — v30.0 (SW 3.30)

Modular EdgeTX subsystem for **RadioMaster TX16S MkII (480×272)** and **TX16S MkIII (800×480 HD)** · **7/7 SD Modules** · **14 `INFO` Screens** · **DE / EN / PL**.

### What's New in v30.0
- **480×272 (TX16S MkII) Scaling Fix:** Eliminated 15 font overlap issues across all 7 modules and improved Fullscreen Widget viewport handling.
- **MultiSwitch v3 PRO (`INFO 11`):** 6 programmable Scenes (`S1..S6`) with `0.0–2.0 s` startup cascade + 5-pattern **COLREG / Morse** signal generator (`1K`, `2K`, `3K`, `1D`, `SOS`).
- **Drive PRO (`drive_pro.lua`):** Asymmetric Scale Speed Limiter (`GV8`, full 100% reverse kept for braking), Cruise Control (`GV9`), and Twin-ESC Balance (`CV10 / CV11`).
- **4-Course Sail Winch Panel (`INFO 14`):** `BEJD / POLW / BAKS / FORD` (`GV7`), jib micro-trim (`GV6`), and gust easing with smooth `Slow Down`.
- **Smart Battery Profiles (`LiPo/LiFe/Pb/NiMH`):** Voltage sag filter (`0–10 s`) and live `ETA`.
- **Scale GPS Speed (`INFO 12`):** 12 scales (`1:10..1:350`), Froude (`√S`) & linear modes.
- **Checklist, Model Logbook & Engine Hours (`INFO 13`):** 4 templates (NS, NSS, RC Plane, Control-Line) + service interval tracking.
- **Full Profile Backup 15/15 (`PTX16_BKP.cfg`).**

### Important Upgrade Notice
Before extracting this release to your microSD card, **delete all existing `*.luac` files** from:
- `/SCRIPTS/TOOLS/`
- `/SCRIPTS/TOOLS/PTX16_MODS/`
- `/WIDGETS/PROFITX16/`
