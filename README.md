<p align="center">
  <img src="docs/assets/hero-banner.svg" alt="MULTIPLEX PROFI TX 16 Master Edition (MPX_Profi_OS) for EdgeTX" width="100%"/>
</p>

<p align="center">
  <a href="https://github.com/Wi-To/MPX_Profi_OS/releases"><img src="https://img.shields.io/badge/release-v30.0_(SW_3.30)-FFCD00?style=for-the-badge&labelColor=14161A" alt="Version"/></a>
  <a href="https://edgetx.org/"><img src="https://img.shields.io/badge/EdgeTX-2.10%2B_%7C_2.11%2B-1E3A8A?style=for-the-badge" alt="EdgeTX"/></a>
  <a href="#supported-hardware"><img src="https://img.shields.io/badge/TX16S-MkII_(480x272)_%26_MkIII_(800x480_HD)-0F766E?style=for-the-badge" alt="Hardware"/></a>
  <a href="https://wi-to.github.io/MPX_Profi_OS/"><img src="https://img.shields.io/badge/Docs-Online_HTML5_Manual-0369A1?style=for-the-badge" alt="Manual"/></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-15803D?style=for-the-badge" alt="License"/></a>
</p>

<p align="center">
  <strong>Language / Język:</strong>
  <b>English</b> ·
  <a href="README.pl.md">Polski</a> ·
  <a href="https://wi-to.github.io/MPX_Profi_OS/">Online HTML5 Manual (EN, 8× SVG)</a> ·
  <a href="https://wi-to.github.io/MPX_Profi_OS/pl.html">Instrukcja PL (8× SVG)</a>
</p>

<p align="center">
  <a href="#live-screen-gallery">Screen Gallery</a> ·
  <a href="#scale-marine--drive-pro-showcase">Drive PRO &amp; Zero-Turn</a> ·
  <a href="#architecture--maps">Architecture &amp; Menus</a> ·
  <a href="#installation">Installation</a> ·
  <a href="#edgetx-resource-map">Resource Map</a>
</p>

---

**MULTIPLEX PROFI TX 16 Master Edition (`MPX_Profi_OS`)** is an autonomous, modular EdgeTX Lua subsystem (**Tool Script + Fullscreen Widget**) that brings the classic **Multiplex PROFI TX 16** ergonomics, 6-menu structure, 5 active LED alarm indicators, and 14 live `INFO` screens to **RadioMaster TX16S MkII** and **TX16S MkIII** transmitters — writing **live and bidirectionally** directly into native EdgeTX model memory.

Engineered for demanding **scale ship & boat modeling (NAVIGA NS / NSS)** as well as **fixed-wing aircraft, helicopters, and multi-function RC models**.

---

## Live Screen Gallery

> All screens run natively at **480×272 (TX16S MkII)** and **800×480 HD (TX16S MkIII)** with full touchscreen + physical button control (`Wheel`, `ENTER`, `PAGE`, `MDL`, `TELE`, `RTN`).

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/screen-01-dashboard.svg" alt="INFO 1 System Dashboard" width="100%"/><br/>
      <b><code>INFO 1</code> — System Dashboard (TX16S MkIII HD)</b><br/>
      <sub>TX-BATT, Model, Flight Mode, 4 Live Sensors, 4 Trims &amp; 4 Dynamic HD Telemetry Pills</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/screen-02-multiswitch.svg" alt="INFO 10 MultiSwitch v3 PRO" width="100%"/><br/>
      <b><code>INFO 10</code> — MultiSwitch 8–16 v3 PRO</b><br/>
      <sub>4×2 Touch Grid (2 Banks), Hardware Triggers (<code>HW*</code>), Interlock Groups (<code>G1..G4</code>) &amp; Native <code>Slow</code></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/screen-03-scenes-colreg.svg" alt="INFO 11 Scenes and COLREG/Morse" width="100%"/><br/>
      <b><code>INFO 11</code> — Scenes S1..S6 (Cascade) &amp; COLREG / Morse</b><br/>
      <sub>6 One-Tap Scenes with 0.0–2.0 s Cascade + 5 Maneuvering &amp; Distress Signals (<code>1K..SOS</code>)</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/screen-04-scale-gps.svg" alt="INFO 12 Scale GPS Speed" width="100%"/><br/>
      <b><code>INFO 12</code> — Scale GPS Speed (Froude √S / Linear)</b><br/>
      <sub>12 Scales (1:10..1:350), Real <code>GSpd</code>, <code>Vmax</code> Record &amp; Target Wake Alert</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/screen-05-checklist-logbook.svg" alt="INFO 13 Checklist and Logbook" width="100%"/><br/>
      <b><code>INFO 13</code> — Pre-Start Checklist, Logbook &amp; Engine Hours</b><br/>
      <sub>6 Touch Items (4 Presets: NS, NSS, Plane, Control-Line), Pack/Ballast/Prop &amp; Service Bar</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/screen-06-sail-4p.svg" alt="INFO 14 Sail Courses 4P" width="100%"/><br/>
      <b><code>INFO 14</code> — Sail Winch 4-Course Memory (NSS)</b><br/>
      <sub>4 Drum Presets (<code>GV7</code>) with Boom Pictograms, Jib Micro-Trim (<code>GV6</code>) &amp; Gust Release</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/screen-07-telemetry-graph.svg" alt="INFO 9 60s Telemetry Graph" width="100%"/><br/>
      <b><code>INFO 9</code> — Live 60-Second Telemetry Graph</b><br/>
      <sub>8 Auto-Scaled Channels (<code>RxBt, Link, VFAS, Curr, Tmp1, Alt, VSpd, TxBt</code>) + Black Box <code>[REC]</code></sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/screen-08-twin-esc-balance.svg" alt="SERVO Twin-ESC Balance" width="100%"/><br/>
      <b><code>SERVO → Twin-ESC Balance</code> (<code>CV10 / CV11</code>)</b><br/>
      <sub>Separate Forward (±25%) &amp; Reverse (±35%) Trim + Per-ESC Deadband Written as 9P Curves</sub>
    </td>
  </tr>
</table>

---

## Scale Marine & Drive PRO Showcase

### Mixer Assistant #8 (Channel Clone) & #9 (Zero-Turn Twin-Motor Pivot)
<p align="center">
  <img src="docs/assets/diagram-zeroturn-clone.svg" alt="Mixer Assistant #8 Channel Clone and #9 Zero-Turn" width="100%"/>
</p>

### Drive PRO Suite (`drive_pro.lua`) & Scale Operations (`scale_ops.lua`)
<p align="center">
  <img src="docs/assets/diagram-drive-pro-suite.svg" alt="Drive PRO Suite and Scale Operations" width="100%"/>
</p>

---

## Key Capabilities (v30.0)

| Subsystem | Highlights |
| :--- | :--- |
| **Dual-Resolution Native UI** | Crisp 480×272 (TX16S MkII) & 800×480 HD (TX16S MkIII) typography, 5 active LED alarm indicators (`BATT`, `TEMP`, `FUEL/mAh`, `LINK`, `WARN`), PIN lock, and active boot `SAFETY` checklist. |
| **MultiSwitch 8–16 v3 PRO** | Hardware triggers (`HW*`), 4 Interlock groups (`G1..G4`), native mixer `Slow (0–6 s)`, `DIR / COD / HYBRID` outputs, **6 cascade scenes (`S1..S6`)**, and a **COLREG / Morse signal generator**. |
| **Drive PRO (`drive_pro.lua`)** | **Asymmetric Scale FWD Limiter (`GV8`)** preserving **100% reverse braking**, **Cruise Control (`GV9`)** with 3 safety overrides, and **Twin-ESC Drive Balance (`CV10 / CV11`)**. |
| **Mixer Assistant v2 (12×)** | 7 aircraft mixes + **#8 Channel Clone**, **#9 Zero-Turn Pivot**, **#10 NSS Sail Winch + 4P Courses (`INFO 14`)**, **#11 Bow Thruster (`L09` throttle cutout)**, and **#12 2D Crane / Turret**. |
| **Safety Auditor & Black Box** | **8 live model checks** (logical switch `L08..L16` collisions, `NOT-AUS`, RF Failsafe, 64-mix limit, channel conflicts, active clamps, `SAFETY`, battery) + **10-session Black Box** (`A / M / R`). |
| **Smart Battery & Scale GPS** | `LiPo / LiFe / Pb / NiMH` presets, auto cell count, **0–10 s voltage sag filter**, live **`ETA`**, Competition Race Timer (`NS / NSS`), and **12-scale Froude/Linear GPS speed**. |
| **Full 15/15 Profile Backup** | One-click export/import (`PTX16_BKP.cfg`) of all 15 `.cfg` files for effortless migration between TX16S MkII and MkIII. |

---

## Architecture & Maps

<p align="center">
  <img src="docs/assets/diagram-architecture.svg" alt="Modular 7/7 Architecture and 15 SD Config Files" width="100%"/>
</p>

<details>
<summary><b>Click to expand: Map of all 14 Live <code>INFO</code> Screens (Fig. 2)</b></summary>
<br/>
<p align="center">
  <img src="docs/assets/diagram-info-carousel.svg" alt="14 INFO Screens Carousel Map" width="100%"/>
</p>
</details>

<details>
<summary><b>Click to expand: Complete Map of the 6 Main Menus (Fig. 3)</b></summary>
<br/>
<p align="center">
  <img src="docs/assets/diagram-6-menus.svg" alt="6 Main Menus Map" width="100%"/>
</p>
</details>

---

## Supported Hardware

| Transmitter | Resolution | Display Mode |
| :--- | :--- | :--- |
| **RadioMaster TX16S MkII** (and compatible 480×272 EdgeTX color radios) | `480×272` | Standard / Fullscreen Widget |
| **RadioMaster TX16S MkIII** (and compatible 800×480 EdgeTX color radios) | `800×480` | HD Mode + 4 Bottom Telemetry Pills |

---

## Installation

> [!WARNING]
> **Upgrading from v28.x / v29.x?** Delete all existing compiled **`*.luac`** files from `/SCRIPTS/TOOLS/`, `/SCRIPTS/TOOLS/PTX16_MODS/`, and `/WIDGETS/PROFITX16/` before copying v30.0 files. EdgeTX may keep executing stale `.luac` bytecode even after replacing `.lua` sources.

1. Download **`Multiplex_PROFI_TX16_EdgeTX_v30.0_MK2_MK3.zip`** from the [Releases](https://github.com/Wi-To/MPX_Profi_OS/releases) page (or copy `SCRIPTS/` and `WIDGETS/` directly from this repository).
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
4. Verify **`SD Modules: 7/7`** on **`INFO 6` (Technik-Display)**.

---

## EdgeTX Resource Map

| Resource | Assignment |
| :--- | :--- |
| `GV6` / `GV7` | Sail Winch micro-jib trim (`GV6`) & 4-course drum memory (`GV7`) |
| `GV8` / `GV9` | Drive PRO Asymmetric Scale FWD Limiter (`GV8`) & Cruise Control (`GV9`) |
| `CV1..CV8` | Coupled Throttle (`CV1..4`) & Pitch (`CV5..8`) 5-point curves for `FM0..FM3` |
| `CV10` / `CV11` | Twin-ESC Drive Balance 9-point output curves (Left / Right) |
| `CV15` | 9-point Throttle Curve (`NOT-AUS` & Slow-Up spool) |
| `L08..L16` | Bow Thruster (`L09`), Trainer (`L10..13`), Sequencer (`L14..16`), MultiPos 2×SW (`L08..16`) |

---

## Documentation

* **English HTML5 User Manual** (8 interactive zoomable inline SVG diagrams, dark mode, search & Print/PDF): [Live Online (GitHub Pages)](https://wi-to.github.io/MPX_Profi_OS/) · [`docs/index.html`](docs/index.html)
* **Polish HTML5 User Manual (Instrukcja obsługi PL)**: [Wersja online](https://wi-to.github.io/MPX_Profi_OS/pl.html) · [`docs/pl.html`](docs/pl.html)

---

## Disclaimer

This is an independent, community-built open-source EdgeTX Lua project created for RC hobbyists. **MULTIPLEX** and **PROFI TX** are registered trademarks of their respective owners. This project is not affiliated with, endorsed by, or sponsored by MULTIPLEX Modellsport GmbH & Co. KG or the EdgeTX team. Always perform full bench/ground checks and verify Failsafe before operating any model.

## License

Released under the [MIT License](LICENSE). Copyright © 2026 Tomasz Wiewiórski.
