# MULTIPLEX PROFI TX 16 Master Edition (`MPX_Profi_OS`) for EdgeTX

[![Version](https://img.shields.io/badge/version-v30.0_(SW_3.30)-FFCD00?style=for-the-badge&labelColor=14161A)](https://github.com/wi-to/MPX_Profi_OS/releases)
[![EdgeTX](https://img.shields.io/badge/EdgeTX-2.10%2B_%7C_2.11%2B-1E3A8A?style=for-the-badge)](https://edgetx.org/)
[![Radios](https://img.shields.io/badge/TX16S-MkII_(480x272)_%26_MkIII_(800x480_HD)-0F766E?style=for-the-badge)](#supported-hardware)
[![UI Languages](https://img.shields.io/badge/UI-PL_%7C_DE_%7C_EN-334155?style=for-the-badge)](#highlights-v300)
[![License](https://img.shields.io/badge/license-MIT-15803D?style=for-the-badge)](LICENSE)

> **Language / Język:** **English** | [Polski (README.pl.md)](README.pl.md) | [Online HTML5 Manual (PL, 8× SVG)](https://wi-to.github.io/MPX_Profi_OS/)

**MULTIPLEX PROFI TX 16 Master Edition (`MPX_Profi_OS`)** is an autonomous, modular EdgeTX Lua subsystem (Tool Script + Fullscreen Widget) that faithfully recreates the classic **Multiplex PROFI TX 16** ergonomics, 6-menu architecture, and 14-screen live telemetry workflow on **RadioMaster TX16S MkII** and **TX16S MkIII** transmitters — writing bidirectionally and live directly into native EdgeTX model memory.

Built for demanding **scale ship & boat modeling (NAVIGA NS / NSS)** as well as **fixed-wing, helicopter, and multi-function RC models**.

---

## Highlights (v30.0)

* **Modular 7/7 Architecture (`PTX16_MODS/`):** Shared Lua modules loaded dynamically by both the Tool Script and Fullscreen Widget, verified live on `INFO 6` (`Moduly SD: 7/7`).
* **Dual-Resolution Native UI:** Collision-free typography and layout for **480×272 (TX16S MkII)** and **800×480 HD (TX16S MkIII)**, with 5 active LED alarm indicators (`AKU`, `TEMP`, `PALIW/mAh`, `LINK`, `ALARM`) and a 2-row touch + physical button control deck.
* **14 Live `INFO` Screens:** System dashboard, 3× EdgeTX timers, telemetry sensors with `MIN/MAX`, Technik-Display, Servo Monitor (`%` & `PWM µs`), 60-second telemetry graph, MultiSwitch grid, Scenes & COLREG/Morse panel, Scale GPS Speed, Pre-start Checklist / Logbook / Engine Hours, and 4-Point Sail Trim (`INFO 14`).
* **MultiSwitch 8–16 v3 PRO:** Hardware triggers (`HW*`), 4 Interlock groups (`G1..G4`), native mixer `Slow Up/Dn (0–6 s)`, direct / 1-CH encoded / hybrid outputs, **6 programmable Scenes (`S1..S6`) with startup cascade (`0.0–2.0 s`)**, and a **COLREG / Morse signal generator** (`1K`, `2K`, `3K`, `1D`, `SOS`).
* **Drive PRO (`drive_pro.lua`):**
  * **Asymmetric Scale Speed Limiter (`GV8`):** Limit forward throttle (`30–100%` manually or via pot/slider) while preserving **100% reverse power** for emergency braking.
  * **Cruise Control (`GV9`):** Constant cruise speed with instant safety disengage (`THR < -15%`, `NOT-AUS`, or `REV/CLR`).
  * **Twin-ESC Drive Balance (`CV10 / CV11`):** Independent forward (`±25%`) and reverse (`±35%`) trim + per-ESC deadband (`0–15%`) saved natively as 9-point EdgeTX curves.
* **Mixer Assistant v2 (12 Templates):** 7 aircraft mixes, **Channel Clone (`#8`)**, **Zero-Turn Twin-Motor Pivot (`#9`)**, **NSS Sail Winch with 4-Course Memory (`#10` + `INFO 14`)**, **Bow Thruster with Throttle Cutout (`#11`, `L09`)**, and **2D Crane / Monitor (`#12`)**.
* **Model Safety Auditor & Black Box:** 8 live diagnostic checks (logical switch collisions `L08..L16`, `NOT-AUS`, RF Failsafe, 64-mixer limit, channel conflicts, calibration clamps, `SAFETY` checklist, battery thresholds) + 10-session Black Box logger.
* **Smart Battery Profiles & Scale GPS:** Chemistry presets (`LiPo`, `LiFe`, `Pb`, `NiMH`), auto cell count, **voltage sag filter (`0–10 s`)**, live `ETA`, and 12-scale GPS speed (`Froude √S` for vessels or linear `S`).
* **Full 15/15 Profile Backup (`PTX16_BKP.cfg`):** One-click export/import of all 15 configuration files for seamless migration between TX16S MkII and MkIII.

---

## Supported Hardware

| Transmitter | Resolution | Display Mode |
| :--- | :--- | :--- |
| **RadioMaster TX16S MkII** (and compatible 480×272 EdgeTX color radios) | `480×272` | Standard / Fullscreen Widget |
| **RadioMaster TX16S MkIII** (and compatible 800×480 EdgeTX color radios) | `800×480` | HD Mode + 4 Bottom Telemetry Pills |

---

## Installation

> **Upgrading from v28.x / v29.x?** Delete all old compiled **`*.luac`** files from `/SCRIPTS/TOOLS/`, `/SCRIPTS/TOOLS/PTX16_MODS/`, and `/WIDGETS/PROFITX16/` before copying v30.0 files. EdgeTX may keep executing stale `.luac` bytecode even after replacing `.lua` sources.

1. Download **`Multiplex_PROFI_TX16_EdgeTX_v30.0_MK2_MK3.zip`** from the [Releases](https://github.com/wi-to/MPX_Profi_OS/releases) page (or copy `SCRIPTS/` and `WIDGETS/` directly from this repository).
2. Extract `SCRIPTS/` and `WIDGETS/` to the root directory of your radio's microSD card:
   ```text
   /SCRIPTS/TOOLS/PROFITX16.lua
   /SCRIPTS/TOOLS/PTX16_MODS/
       ├── l10n.lua        # DE / EN / PL localization
       ├── mxa.lua         # Mixer Assistant v2 (12 templates) + Sail 4P (INFO 14)
       ├── msw.lua         # MultiSwitch v3 PRO + Scenes S1..S6 + COLREG/Morse
       ├── log_grp.lua     # 10-session Black Box + 60s Telemetry Graph
       ├── pro_ext.lua     # Safety Auditor + Battery/Sag/ETA + Race Timer + Pitch/Thr
       ├── drive_pro.lua   # Scale FWD Limiter (GV8) + Cruise (GV9) + 2xESC Balance (CV10/11)
       └── scale_ops.lua   # Scale GPS Speed (INFO 12) + Checklist/Logbook/Engine Hours (INFO 13)
   /WIDGETS/PROFITX16/main.lua
   ```
3. Launch as a **Tool Script** (`SYS → Tools → PROFITX16`) or configure a single **App mode** screen (`TELE → Layout → App mode`) and assign the **`PROFITX16`** Fullscreen Widget.
4. Verify **`Moduly SD: 7/7`** on **`INFO 6` (Technik-Display)**.

---

## EdgeTX Resource Map

| Resource | Assignment |
| :--- | :--- |
| `GV6` / `GV7` | Sail Winch micro-jib trim (`GV6`) & 4-course memory (`GV7`) |
| `GV8` / `GV9` | Drive PRO Scale FWD Limiter (`GV8`) & Cruise Control (`GV9`) |
| `CV1..CV8` | Coupled Throttle (`CV1..4`) & Pitch (`CV5..8`) curves for `FM0..FM3` |
| `CV10` / `CV11` | Twin-ESC Drive Balance 9-point curves (Left / Right) |
| `CV15` | 9-point Throttle Curve (`NOT-AUS` & spool-up) |
| `L08..L16` | Bow Thruster (`L09`), Trainer (`L10..13`), Sequencer (`L14..16`), MultiPos 2×SW (`L08..16`) |

---

## Documentation

* Complete standalone **HTML5 User Manual** with 8 interactive zoomable inline SVG diagrams (Polish): [`docs/index.html`](docs/index.html) · [Live GitHub Pages](https://wi-to.github.io/MPX_Profi_OS/).
* Once **GitHub Pages** is enabled for the `/docs` folder on `main`, the manual is automatically live online.

---

## Disclaimer

This is an independent, community-built open-source EdgeTX Lua project created for RC hobbyists. **MULTIPLEX** and **PROFI TX** are registered trademarks of their respective owners. This project is not affiliated with, endorsed by, or sponsored by MULTIPLEX Modellsport GmbH & Co. KG or the EdgeTX team. Always perform full bench/ground checks and verify Failsafe before operating any model.

## License

Released under the [MIT License](LICENSE). Copyright © 2026 Tomasz Wiewiórski.
