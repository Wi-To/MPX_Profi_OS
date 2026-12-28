# Changelog

All notable changes to **MULTIPLEX PROFI TX 16 Master Edition (`MPX_Profi_OS`)** are documented in this file.

## [30.0] - 2026-12-20
### Added
- **MultiSwitch v3 PRO Scenes & Cascade (`INFO 11`):** 6 programmable scenes (`S1..S6`: `DZIEN`, `NOC`, `PORT`, `AKCJA`, `ALARM`, `WYLACZ`) with configurable startup cascade (`0.0–2.0 s`), one-key snapshot save (`PRZYP.`), and hardware trigger support (`*`).
- **COLREG / Morse Signal Generator (`INFO 11`):** 5 maneuvering & distress signals (`1K(P)`, `2K(L)`, `3K(W)`, `1D(!)`, `SOS`) keying any MultiSwitch channel directly in PWM (bypassing Slow) with radio audio sidetone.
- **Drive PRO Module (`drive_pro.lua`, `PTX16_DRV.cfg`):**
  - Asymmetric Scale Speed Limiter (`GV8`, `30–100%` manual or pot/slider) preserving **100% reverse throttle** for emergency braking.
  - Cruise Control (`GV9`, `10–100%`) with instant override disengage on `THR < -15%`, `NOT-AUS`, or `REV/CLR`.
  - Twin-ESC Drive Balance (`CV10 / CV11`): independent FWD (`±25%`) and REV (`±35%`) trim + per-ESC deadband (`0–15%`).
- **Sail Winch 4-Course Memory (`INFO 14`):** 4 preset drum positions (`BEJD / POLW / BAKS / FORD` on `GV7`), micro-jib trim (`GV6`), and gust easing with smooth `Slow Down` recovery.
- **Smart Battery Profiles, Sag Filter & ETA:** `LiPo / LiFe / Pb / NiMH` chemistries, auto cell detection, `0–10 s` voltage sag filter, average current, and estimated remaining runtime (`ETA`).
- **Scale Operations Module (`scale_ops.lua`, `PTX16_OPS.cfg`):**
  - Scale GPS Speed (`INFO 12`): 12 scales (`1:10..1:350`), Froude (`√S`) and linear (`S`) scaling, `Vmax` tracking, and target speed alarm.
  - Pre-start Checklist (6 touch items, 4 templates: NS, NSS, Plane, Control-Line), Technical Logbook (battery, ballast, prop), and Engine Hours (`MTH`) with service reminder (`INFO 13`).
- **Full Profile Backup `15/15` (`PTX16_BKP.cfg`):** Expanded backup/restore covering all 15 `.cfg` files.
- **Documentation:** Updated offline HTML5 manual (`docs/index.html`) with 8 zoomable inline SVG diagrams (including restored `#8 Channel Clone` & `#9 Zero-Turn` hull diagram).

### Fixed
- **TX16S MkII (`480×272`) Scaling & Typography:** Resolved 15 font collisions (`GFX.fSmlB`, `GFX.fMidB`, dynamic `GFX.fTiny` across all 7 modules) and safeguarded Fullscreen Widget viewport scaling.

---

## [29.0] - 2026-12-20
### Added
- **Modular Architecture (`PTX16_MODS/` 5/5):** Split `l10n.lua`, `mxa.lua`, `msw.lua`, `log_grp.lua`, `pro_ext.lua` (~103 KB reduction in core script).
- **Model Safety Auditor:** 8 live diagnostic checks accessible from `PAMIEC` or via `REV/CLR` in Assignment Map.
- **MultiSwitch v2 PRO:** Hardware rising-edge switches (`HW*`), Interlock groups (`G1..G4`), and native mixer `Slow Up/Dn (0–6 s)`.
- **Mixer Assistant v2 (12 templates):** Added `#10 Sail Winch (NSS)`, `#11 Bow Thruster (L09 cutout)`, and `#12 2D Crane / Monitor`.
- **mAh Capacity Counter, Competition Race Timer (NS/NSS presets + Black Box `[R]` tag), Coupled Pitch/Throttle Curves (`CV1..8`), and 13/13 Backup.**
