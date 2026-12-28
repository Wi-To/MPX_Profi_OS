<p align="center">
  <img src="docs/assets/hero-banner.svg" alt="MULTIPLEX PROFI TX 16 Master Edition (MPX_Profi_OS) dla EdgeTX" width="100%"/>
</p>

<p align="center">
  <a href="https://github.com/Wi-To/MPX_Profi_OS/releases"><img src="https://img.shields.io/badge/wersja-v30.0_(SW_3.30)-FFCD00?style=for-the-badge&labelColor=14161A" alt="Wersja"/></a>
  <a href="https://edgetx.org/"><img src="https://img.shields.io/badge/EdgeTX-2.10%2B_%7C_2.11%2B-1E3A8A?style=for-the-badge" alt="EdgeTX"/></a>
  <a href="#obsługiwany-sprzęt"><img src="https://img.shields.io/badge/TX16S-MkII_(480x272)_%26_MkIII_(800x480_HD)-0F766E?style=for-the-badge" alt="Sprzęt"/></a>
  <a href="https://wi-to.github.io/MPX_Profi_OS/pl.html"><img src="https://img.shields.io/badge/Instrukcja-HTML5_PL_Online-0369A1?style=for-the-badge" alt="Instrukcja"/></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/licencja-MIT-15803D?style=for-the-badge" alt="Licencja"/></a>
</p>

<p align="center">
  <strong>Język / Language:</strong>
  <a href="README.md">English</a> ·
  <b>Polski</b> ·
  <a href="https://wi-to.github.io/MPX_Profi_OS/">Online HTML5 Manual (EN, 8× SVG)</a> ·
  <a href="https://wi-to.github.io/MPX_Profi_OS/pl.html">Instrukcja PL (8× SVG)</a>
</p>

---

**MULTIPLEX PROFI TX 16 Master Edition (`MPX_Profi_OS`)** to autonomiczny, modularny podsystem Lua dla EdgeTX (**Tool Script + Fullscreen Widget**), odwzorowujący ergonomię, strukturę 6 menu, 5 aktywnych kontrolek LED i 14 ekranów `INFO` nadajnika **Multiplex PROFI TX 16** na aparaturach **RadioMaster TX16S MkII** i **TX16S MkIII** — z dwukierunkowym zapisem na żywo w natywnej pamięci aktywnego modelu EdgeTX.

Stworzony z myślą o **modelarstwie szkutniczym (NAVIGA NS i NSS)** oraz wymagających modelach lotniczych, śmigłowcowych i wielofunkcyjnych.

---

## Galeria ekranów na żywo

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/screen-01-dashboard.svg" alt="INFO 1 Pulpit systemowy" width="100%"/><br/>
      <b><code>INFO 1</code> — Pulpit systemowy (TX16S MkIII HD)</b><br/>
      <sub>AKU-TX, Model, Faza FM, 4 czujniki, 4 trymery i 4 dynamiczne pigułki telemetrii HD</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/screen-02-multiswitch.svg" alt="INFO 10 MultiSwitch v3 PRO" width="100%"/><br/>
      <b><code>INFO 10</code> — MultiSwitch 8–16 v3 PRO</b><br/>
      <sub>Siatka dotykowa 4×2 (2 banki), wyzwalanie <code>HW*</code>, grupy wykluczania <code>G1..G4</code> i <code>Slow</code></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/screen-03-scenes-colreg.svg" alt="INFO 11 Sceny i COLREG/Morse" width="100%"/><br/>
      <b><code>INFO 11</code> — Sceny S1..S6 (Kaskada) i COLREG / Morse</b><br/>
      <sub>6 scen z kaskadą rozruchową 0.0–2.0 s + 5 sygnałów manewrowych i wzywania pomocy (<code>1K..SOS</code>)</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/screen-04-scale-gps.svg" alt="INFO 12 Prędkość makietowa GPS" width="100%"/><br/>
      <b><code>INFO 12</code> — Prędkość makietowa GPS (Froude √S / Liniowy)</b><br/>
      <sub>12 skal (1:10..1:350), rzeczywiste <code>GSpd</code>, rekord <code>Vmax</code> i alarm nadmiernej fali</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/screen-05-checklist-logbook.svg" alt="INFO 13 Checklista i Metryczka" width="100%"/><br/>
      <b><code>INFO 13</code> — Checklista przedstartowa, Metryczka i Motogodziny</b><br/>
      <sub>6 punktów dotykowych (4 szablony: NS, NSS, Samolot, Uwięź), pakiet/balast/śruba i serwis</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/screen-06-sail-4p.svg" alt="INFO 14 Kursy żagla 4P" width="100%"/><br/>
      <b><code>INFO 14</code> — Winda żaglowa: Pamięć 4 kursów (NSS)</b><br/>
      <sub>4 pozycje bębna (<code>GV7</code>) z piktogramami bomu, mikro-trym foka (<code>GV6</code>) i szkwał</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/screen-07-telemetry-graph.svg" alt="INFO 9 Wykres telemetrii 60 s" width="100%"/><br/>
      <b><code>INFO 9</code> — Wykres telemetrii 60 s na żywo</b><br/>
      <sub>8 autoskalowanych kanałów + statystyki <code>Min / Śr / Maks</code> + Czarna skrzynka <code>[REC]</code></sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/screen-08-twin-esc-balance.svg" alt="SERWO Balans 2xESC" width="100%"/><br/>
      <b><code>SERWO → Balans 2×ESC</code> (<code>CV10 / CV11</code>)</b><br/>
      <sub>Osobna korekta przód (±25%) i wstecz (±35%) + strefa martwa obu ESC jako krzywe 9P</sub>
    </td>
  </tr>
</table>

---

## Napęd różnicowy Zero-Turn i pakiet Napęd PRO

<p align="center">
  <img src="docs/assets/diagram-zeroturn-clone.svg" alt="Asystent #8 Klon kanału i #9 Zero-Turn" width="100%"/>
</p>

<p align="center">
  <img src="docs/assets/diagram-drive-pro-suite.svg" alt="Napęd PRO, Balans 2xESC, GPS Froude i Metryczka" width="100%"/>
</p>

---

## Architektura modularna (7/7) i mapy systemu

<p align="center">
  <img src="docs/assets/diagram-architecture.svg" alt="Architektura modularna 7/7 i 15 plików SD" width="100%"/>
</p>

<details>
<summary><b>Rozwiń: Mapa wszystkich 14 ekranów <code>INFO</code></b></summary>
<br/>
<p align="center">
  <img src="docs/assets/diagram-info-carousel.svg" alt="Mapa 14 ekranów INFO" width="100%"/>
</p>
</details>

<details>
<summary><b>Rozwiń: Pełna mapa 6 głównych menu</b></summary>
<br/>
<p align="center">
  <img src="docs/assets/diagram-6-menus.svg" alt="Mapa 6 głównych menu" width="100%"/>
</p>
</details>

---

## Obsługiwany sprzęt

| Aparatura | Rozdzielczość | Tryb |
| :--- | :--- | :--- |
| **RadioMaster TX16S MkII** (i zgodne radia EdgeTX 480×272) | `480×272` | Standard / Fullscreen Widget |
| **RadioMaster TX16S MkIII** (i zgodne radia EdgeTX 800×480) | `800×480` | Tryb HD + 4 pigułki telemetrii |

---

## Szybka instalacja

> [!WARNING]
> **Aktualizacja ze starszej wersji:** usuń wszystkie stare pliki skompilowane **`*.luac`** z `/SCRIPTS/TOOLS/`, `/SCRIPTS/TOOLS/PTX16_MODS/` oraz `/WIDGETS/PROFITX16/` przed wgraniem v30.0.

1. Pobierz archiwum z zakładki [Releases](https://github.com/Wi-To/MPX_Profi_OS/releases) lub skopiuj katalogi `SCRIPTS/` i `WIDGETS/` z repozytorium.
2. Wgraj katalogi `SCRIPTS/` i `WIDGETS/` do katalogu głównego karty microSD.
3. Uruchom z `SYS → Tools → PROFITX16` albo przypisz widżet `PROFITX16` na ekranie w układzie **App mode**.
4. Na ekranie **`INFO 6`** potwierdź status **`Moduly SD: 7/7`**.

---

## Dokumentacja

* **Instrukcja HTML5 online (PL, 8× SVG):** [Wersja online](https://wi-to.github.io/MPX_Profi_OS/pl.html) · [`docs/pl.html`](docs/pl.html)
* **Instrukcja HTML5 online (EN, 8× SVG):** [Live GitHub Pages](https://wi-to.github.io/MPX_Profi_OS/) · [`docs/index.html`](docs/index.html)

---

## Nota prawna (Disclaimer)

Projekt jest niezależnym, społecznościowym oprogramowaniem open-source dla systemu EdgeTX. Nazwy **MULTIPLEX** i **PROFI TX** są zastrzeżonymi znakami towarowymi ich właścicieli. Projekt nie jest powiązany ani wspierany przez MULTIPLEX Modellsport GmbH & Co. KG. Przed każdym startem lub wodowaniem wykonaj pełny test naziemny i zweryfikuj ustawienia Failsafe.

## Licencja

Udostępniono na licencji [MIT](LICENSE). Copyright © 2026 Tomasz Wiewiórski.
