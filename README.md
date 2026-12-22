# Satellite Link Simulations (SAT_COMM)

MATLAB simulations comparing LEO, MEO and GEO satellite links as seen from KNUST in Kumasi, Ghana. Four scripts cover orbits and coverage, Ku-band link budgets, LEO Doppler shift and propagation delay.

![LEO, MEO and GEO constellations with their coverage footprints, and access links to KNUST](figures/constellations_3d.png)

*3 GEO (red), 12 MEO (green) and 20 LEO (blue) satellites with their coverage footprints. Dotted lines are links to the KNUST ground station.*

## Main results

| | LEO (550 km) | MEO (20,200 km) | GEO (35,786 km) |
|---|---|---|---|
| Satellites simulated | 20 | 12 | 3 |
| Time in view from KNUST (6 h) | 27% | 100% | 100% |
| Earth covered by one satellite (10° mask) | 1.7% | 29.9% | 34.1% |
| Downlink margin at 30° elevation | 45.8 dB | 18.6 dB | 14.1 dB |
| One-way delay through one satellite | 6–15 ms | 137–167 ms | 241–273 ms |

LEO gives the lowest delay and the strongest signal, but it needs many satellites for continuous coverage and has the largest Doppler shift: up to 275 kHz at 12 GHz.

## Lab 1: Orbits and coverage

**Question:** how often is each constellation visible from KNUST, and at what delay?

![Ground tracks over six hours](figures/lab1_plot1.png)
![Best elevation angle over time](figures/lab1_plot2.png)

- One GEO satellite stays fixed at 50.7° elevation for the whole window.
- Three to five MEO satellites are always in view.
- LEO passes last only a few minutes. With 20 satellites, KNUST has no LEO link for 73% of the time.

More plots: [delay over time](figures/lab1_plot3.png), [satellites in view](figures/lab1_plot4.png)

## Lab 2: Ku-band link budget

**Question:** does a 40 Mbps link (QPSK, rate 2/3, 36 MHz transponder) close at each altitude?

![Downlink margin against elevation angle](figures/lab2_plot2.png)

| 30° elevation | LEO | MEO | GEO |
|---|---|---|---|
| Free-space path loss, 12 GHz | 174.0 dB | 201.2 dB | 205.8 dB |
| Downlink margin | 45.8 dB | 18.6 dB | 14.1 dB |
| Uplink margin | 43.3 dB | 16.0 dB | 11.5 dB |

All three clear the 3 dB target. The same satellite power and antenna gain are used at every altitude, so the differences come from distance alone. A real LEO satellite would use a smaller payload.

More plots: [received power against altitude](figures/lab2_plot1.png)

## Lab 3: Doppler shift in LEO

**Question:** how much frequency shift must a receiver track during one LEO pass?

![Doppler shift and elevation during one pass](figures/lab3_plot1.png)
![Doppler rate during one pass](figures/lab3_plot3.png)

- At 550 km and 12 GHz, the shift swings from +275 kHz to −275 kHz in about 8 minutes.
- The shift is largest at low elevation, but it changes fastest overhead, at about 3.9 kHz/s. That is the hardest moment for a receiver to track.
- Doppler scales with carrier frequency: 37 kHz in L-band (1.6 GHz) against 459 kHz in Ka-band (20 GHz).

More plots: [by carrier band](figures/lab3_plot2.png), [by altitude](figures/lab3_plot4.png)

## Lab 4: Propagation delay against fibre

**Question:** when is a satellite route faster than fibre?

![One-way delay against distance](figures/lab4_plot2.png)

| One-way delay | Distance | Fibre | LEO | MEO | GEO |
|---|---|---|---|---|---|
| Kumasi–Accra | 194 km | 9.0 ms | 9.1 ms | 154.7 ms | 260.1 ms |
| Kumasi–London | 4,987 km | 45.0 ms | 35.9 ms | 154.7 ms | 260.1 ms |
| Kumasi–New York | 8,046 km | 60.3 ms | 52.0 ms | 154.7 ms | 260.1 ms |

- LEO and fibre are close. LEO comes out ahead on long routes because light travels about 1.5 times faster in space than in glass.
- That gap depends on the assumed processing delays, so it is not a firm ranking.
- GEO always exceeds the 150 ms one-way delay that ITU-T G.114 prefers for voice calls. MEO exceeds it below about 40° elevation.

More plots: [delay against elevation](figures/lab4_plot1.png), [round-trip delay](figures/lab4_plot3.png), [delay budget](figures/lab4_plot4.png)

## Assumptions and limits

- **Orbits:** ideal circular two-body orbits, with no drag or perturbations.
- **Link budget:** fixed 2 dB rain loss. Heavy tropical rain at Ku-band can be far worse, so these margins are not a design for Ghana.
- **Doppler:** the satellite passes directly overhead and Earth's rotation is ignored, an error of at most about 7%.
- **Delay:** processing delays and hop counts are typical assumed values. Fibre follows the shortest path between cities, so real fibre delays are higher. Long LEO routes use inter-satellite links.

## Running the scripts

1. Download the repository and make it the current folder in MATLAB.
2. Run `SAT_LAB_1`, `SAT_LAB_2`, `SAT_LAB_3` or `SAT_LAB_4`. They are independent.
3. Results print to the Command Window and plots are saved to `figures/`.

Tested on MATLAB R2023a.

| Script | Toolboxes |
|---|---|
| `SAT_LAB_1.m` | Satellite Communications, Mapping (internet needed for the map) |
| `SAT_LAB_2.m` | Satellite Communications or Phased Array System |
| `SAT_LAB_3.m` | None |
| `SAT_LAB_4.m` | Satellite Communications or Phased Array System |

Lab 1 also opens four 3D animations. The image at the top is from the last one.

## About

Based on lab work for the satellite communications course (TE456) at Kwame Nkrumah University of Science and Technology (KNUST), corrected and extended in December 2026. Claude (Anthropic) assisted with code corrections and documentation. All results shown come from my own MATLAB runs.

**Michael Kofi Amegah** · [GitHub](https://github.com/mikelak25-GIT) · [LinkedIn](https://linkedin.com/in/michael-amegah-526664268)

3D view imagery: Esri, Vantor, Earthstar Geographics and the GIS User Community. Code released under the [MIT License](LICENSE).
