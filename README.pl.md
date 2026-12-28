# MULTIPLEX PROFI TX 16 Master Edition (`MPX_Profi_OS`) dla EdgeTX

[![Wersja](https://img.shields.io/badge/wersja-v30.0_(SW_3.30)-FFCD00?style=for-the-badge&labelColor=14161A)](https://github.com/wi-to/MPX_Profi_OS/releases)
[![EdgeTX](https://img.shields.io/badge/EdgeTX-2.10%2B_%7C_2.11%2B-1E3A8A?style=for-the-badge)](https://edgetx.org/)
[![Aparatury](https://img.shields.io/badge/TX16S-MkII_(480x272)_%26_MkIII_(800x480_HD)-0F766E?style=for-the-badge)](#obsługiwany-sprzęt)
[![Języki](https://img.shields.io/badge/Interfejs-PL_%7C_DE_%7C_EN-334155?style=for-the-badge)](#najważniejsze-funkcje-v300)
[![Licencja](https://img.shields.io/badge/licencja-MIT-15803D?style=for-the-badge)](LICENSE)

> **Język / Language:** [English (README.md)](README.md) | **Polski** | [Interaktywna instrukcja HTML5 online (8× SVG)](https://wi-to.github.io/MPX_Profi_OS/)

**MULTIPLEX PROFI TX 16 Master Edition (`MPX_Profi_OS`)** to autonomiczny, modularny podsystem Lua dla EdgeTX (Tool Script + Fullscreen Widget), odwzorowujący ergonomię, strukturę 6 menu i 14 ekranów informacyjnych nadajnika **Multiplex PROFI TX 16** na aparaturach **RadioMaster TX16S MkII** i **TX16S MkIII** — z dwukierunkowym zapisem na żywo w natywnej pamięci aktywnego modelu EdgeTX.

Stworzony z myślą o **modelarstwie szkutniczym (NAVIGA NS i NSS)** oraz wymagających modelach lotniczych, śmigłowcowych i wielofunkcyjnych.

---

## Najważniejsze funkcje (v30.0)

* **Modularna architektura 7/7 (`PTX16_MODS/`):** współdzielone moduły ładowane przez Tool Script i Fullscreen Widget (status `Moduly SD: 7/7` na ekranie `INFO 6`).
* **Poprawione skalowanie MkII (480×272) i tryb HD MkIII (800×480):** 5 aktywnych kontrolek LED (`AKU`, `TEMP`, `PALIW/mAh`, `LINK`, `ALARM`), 2-rzędowa klawiatura dotykowa i pełne mapowanie przycisków fizycznych TX16S.
* **14 ekranów `INFO`:** Pulpit systemowy, Stopery T1..T3, Czujniki z `MIN/MAX`, Technik-Display, Monitor serw (`%` / `PWM µs`), Wykres 60 s, MultiSwitch, Sceny i COLREG/Morse, Prędkość makietowa GPS, Checklista/Metryczka/Motogodziny oraz Kursy żagla 4P (`INFO 14`).
* **MultiSwitch 8–16 v3 PRO:** wyzwalanie HW (`*`), grupy wykluczania `G1..G4`, `Slow 0–6 s`, 3 tryby wyjść (`BEZP / KOD / HYBRYDA`), **6 scen `S1..S6` z kaskadą rozruchową (`0.0–2.0 s`)** oraz **generator COLREG / Morse** (`1K(P)`, `2K(L)`, `3K(W)`, `1D(!)`, `SOS`).
* **Napęd PRO (`drive_pro.lua`):** asymetryczny ogranicznik makietowy `FWD` na `GV8` (z zachowaniem **100% mocy na wstecznym** do hamowania), Tempomat na `GV9` z natychmiastowym rozłączeniem awaryjnym oraz **Balans 2×ESC (`CV10 / CV11`)** z osobną korektą przód/tył i strefą martwą.
* **Asystent Mikserów v2 (12 szablonów):** 7 mikserów lotniczych, `#8 KLON KANAŁU`, `#9 ZERO-TURN (2× silnik różnicowy)`, `#10 WINDA ŻAGLOWA + Kursy 4P`, `#11 STER STRUMIENIOWY (L09)` i `#12 DŹWIG / ARMATKA 2D`.
* **Audytor Bezpieczeństwa (8 testów live), Profile pakietów (`LiPo/LiFe/Pb/NiMH`) z filtrem przysiadu `Sag` i `ETA`, Stoper zawodniczy (NS/NSS) oraz Pełny Backup `15/15` (`PTX16_BKP.cfg`).**

---

## Obsługiwany sprzęt

| Aparatura | Rozdzielczość | Tryb |
| :--- | :--- | :--- |
| **RadioMaster TX16S MkII** (i zgodne radia EdgeTX 480×272) | `480×272` | Standard / Fullscreen Widget |
| **RadioMaster TX16S MkIII** (i zgodne radia EdgeTX 800×480) | `800×480` | Tryb HD + 4 pigułki telemetrii |

---

## Szybka instalacja

> **Aktualizacja ze starszej wersji:** usuń wszystkie stare pliki skompilowane **`*.luac`** z `/SCRIPTS/TOOLS/`, `/SCRIPTS/TOOLS/PTX16_MODS/` oraz `/WIDGETS/PROFITX16/` przed wgraniem v30.0.

1. Pobierz archiwum z zakładki [Releases](https://github.com/wi-to/MPX_Profi_OS/releases) lub skopiuj katalogi `SCRIPTS/` i `WIDGETS/` z repozytorium.
2. Wgraj katalogi `SCRIPTS/` i `WIDGETS/` do katalogu głównego karty microSD.
3. Uruchom z `SYS → Tools → PROFITX16` albo przypisz widżet `PROFITX16` na ekranie w układzie **App mode**.
4. Na ekranie **`INFO 6`** potwierdź status **`Moduly SD: 7/7`**.

---

## Nota prawna (Disclaimer)

Projekt jest niezależnym, społecznościowym oprogramowaniem open-source dla systemu EdgeTX. Nazwy **MULTIPLEX** i **PROFI TX** są zastrzeżonymi znakami towarowymi ich właścicieli. Projekt nie jest powiązany ani wspierany przez MULTIPLEX Modellsport GmbH & Co. KG. Przed każdym startem lub wodowaniem wykonaj pełny test naziemny i zweryfikuj ustawienia Failsafe.

## Licencja

Udostępniono na licencji [MIT](LICENSE). Copyright © 2026 Tomasz Wiewiórski.
