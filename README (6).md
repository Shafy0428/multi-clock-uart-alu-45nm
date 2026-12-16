# Multi-Clock UART–ALU SoC — RTL-to-Layout in 45 nm

![PDK](https://img.shields.io/badge/PDK-Cadence%20gpdk045%2045nm-7c3aed)
![Synthesis](https://img.shields.io/badge/Synthesis-Cadence%20Genus%2025.10-1e2a4a)
![P&R](https://img.shields.io/badge/P%26R-Innovus%2025.10-1e2a4a)
![LEC](https://img.shields.io/badge/LEC-Conformal%2025.20-1e2a4a)
![Clocks](https://img.shields.io/badge/Clocks-2%20primary%20%2B%203%20generated-f59e0b)
![Status](https://img.shields.io/badge/Status-Routed%20%7C%20timing%20%26%20DRC%20clean-7c3aed)

A UART-controlled system (`SYS_TOP`) with a register file, an 8-bit ALU and two unrelated clock domains. I took it from RTL through synthesis, equivalence checking, floorplan, power plan, placement, CTS, routing and post-route sign-off in Cadence's 45 nm generic PDK. The final routed design has **+0.297 ns setup slack**, **zero hold violations**, **zero DRVs**, and clean DRC, connectivity and antenna reports.

<p align="center">
  <img src="docs/images/05_routed_layout.png" alt="Final routed layout of SYS_TOP" width="620">
</p>

## Table of contents

- [Results at a glance](#results-at-a-glance)
- [Design and technology](#design-and-technology)
- [Flow](#flow)
- [Layout snapshots](#layout-snapshots)
- [Stage-by-stage summary](#stage-by-stage-summary)
- [Key engineering problems and how I solved them](#key-engineering-problems-and-how-i-solved-them)
- [Known limitations](#known-limitations)
- [Tools](#tools)
- [Author](#author)

## Results at a glance

| Metric | Result |
|---|---|
| Post-route setup WNS / TNS | **+0.297 ns** / 0.000 ns (1,198 paths, 0 violating) |
| Post-route hold WNS / violating paths | **0.000 ns** / 0 |
| DRVs (max cap / max tran / max fanout) | 0 / 0 / 0 |
| Innovus DRC / connectivity / antenna | 0 violations / no problems / no violations |
| Logical equivalence (RTL vs. netlist) | **365 / 365** compared points equivalent |
| Clock skew (slow corner) | REF_CLK **59 ps** · UART_CLK **99 ps** (target 102 ps) |
| Clock-tree cells | 27 (21 buffers, 1 inverter, 5 logic) |
| Standard-cell area (synthesis) | 4,735.7 µm² · 1,495 cells (362 sequential) |
| Die / core | 113.0 × 109.8 µm / 99.0 × 95.8 µm |
| Density | 50% at floorplan → 76.8% final (100% with fillers) |
| Power (Genus estimate) | 236 µW (77% in registers) |

## Design and technology

`SYS_TOP` receives commands over a UART link. `SYS_CTRL` decodes each frame to read or write the 16 × 8 register file or to run an ALU operation, and sends the result back out over UART TX. The register file also holds the UART configuration. The control logic runs on a fast reference clock and the UART runs on its own slow clock, so every signal that crosses between them goes through a synchroniser.

<p align="center">
  <img src="docs/images/clock_domains.svg" alt="Clock domains and CDC bridges in SYS_TOP" width="860">
</p>

| Clock | Defined on | Period | Frequency | Drives |
|---|---|---|---|---|
| `REF_CLK` | input port | 5.5 ns | 181.8 MHz | SYS_CTRL, register file, FIFO write side |
| `ALU_CLK` | `U0_CLK_GATE/GATED_CLK` | 5.5 ns | REF_CLK ÷ 1 (gated) | ALU |
| `UART_CLK` | input port | 30 ns | 33.3 MHz | UART reference |
| `UART_RX_CLK` | `U1_ClkDiv/o_div_clk` | 30 ns | modelled as ÷ 1 | UART receiver |
| `UART_TX_CLK` | `U0_ClkDiv/o_div_clk` | 960 ns | UART_CLK ÷ 32 | UART transmitter, FIFO read side |

| Item | Detail |
|---|---|
| Top module | `SYS_TOP`: 28 Verilog source files |
| Technology | Cadence gpdk045 (45 nm), `gsclib045` standard cells, 11 metal layers |
| Timing libraries | `slow_vdd1v0` (setup, PVT 0.9 V / 125 °C) · `fast_vdd1v0` (hold) |
| CDC structures | 2-flop 8-bit `DATA_SYNC` with enable pulse, depth-8 async FIFO with Gray-coded pointers, 2 × `RST_SYNC` |
| Constraints | 200 ps setup / 100 ps hold uncertainty on every clock, 20 ns I/O delays, 0.1 pF output loads, two asynchronous clock groups |

## Flow

<p align="center">
  <img src="docs/images/flow.svg" alt="RTL-to-layout flow for the multi-clock SoC" width="760">
</p>

## Layout snapshots

| Floorplan | Power plan |
|---|---|
| <img src="docs/images/01_floorplan.png" alt="Floorplan" width="400"> | <img src="docs/images/02_power_plan.png" alt="Power plan" width="400"> |
| Core rows, well-tap columns, endcaps, perimeter placement blockages; inputs on the left edge, outputs on the right | VDD/VSS core rings, four vertical stripe pairs, follow-pin rails on every row |

| Placement | Clock tree |
|---|---|
| <img src="docs/images/03_placement.png" alt="Placement" width="400"> | <img src="docs/images/04_clock_tree.png" alt="Clock tree" width="400"> |
| Placed standard cells after pre-CTS optimisation, well-tap columns in green | Post-CTS clock trees: two clock nets highlighted, clock-tree buffers in yellow |

| Routing close-up | Amoeba view |
|---|---|
| <img src="docs/images/05b_routing_zoom.png" alt="Close-up of detail routing" width="400"> | <img src="docs/images/06_amoeba_view.png" alt="Amoeba view of module placement" width="400"> |
| Detail routing over the standard-cell rows, with VDD/VSS follow-pin rails | Hierarchical module regions after placement |

## Stage-by-stage summary

**1 · RTL and constraints.** There are 28 Verilog modules. The SDC defines `REF_CLK` and `UART_CLK` on ports and three generated clocks on the clock-gate and divider outputs. It also puts `{REF_CLK, ALU_CLK}` and `{UART_CLK, UART_RX_CLK, UART_TX_CLK}` into two asynchronous clock groups, so the tools don't time the paths through the synchronisers.

**2 · Synthesis (Genus).** I ran `syn_generic → syn_map → syn_opt` at medium effort against the slow library. The result is 1,495 cells and 4,735.7 µm², with zero violating paths in every clock group. The tightest path was REF_CLK → ALU_CLK, from the register file through the ALU divider into `ALU_OUT[0]`: a 4.39 ns data path with **+816 ps** slack. The UART clocks have large margins (+8.9 ns and up).

**3 · Logical equivalence (Conformal).** I compared the golden RTL with the revised gate-level netlist. Of the 370 golden key points, 369 mapped. All **365 compared points are equivalent**: 3 POs, 361 DFFs and 1 latch.

**4 · Floorplan.** Aspect ratio 0.97, 50% target utilisation and a 7 µm core margin give a 113.0 × 109.8 µm die. `REF_CLK` sits alone on Metal7 on the left edge. `UART_CLK`, `RST_N` and `UART_RX_IN` are on Metal3 on the left, and the three outputs are on the right. I added hard placement and routing blockages around the core edge, then FILL4 endcaps and FILL16 well-taps.

**5 · Power plan.** The VDD/VSS core ring is on Metal9 (horizontal) and Metal8 (vertical), 1.8 µm wide. There are four sets of vertical Metal6 stripes and follow-pin rails from `sroute`, with power vias rebuilt layer by layer. `verifyConnectivity` and `verifyPowerVia` both reported no problems. I also placed spare-cell modules (INV, BUF, NAND, NOR, AOI/OAI, XOR, MUX, scan flop, clock buffer/inverter) on a 50 × 45 µm grid for later ECOs.

**6 · Placement and pre-CTS optimisation.** After `place_design`, `checkPlace` and `optDesign -preCTS` (plus the CoreSiteDouble row fix below), pre-CTS setup closed at +7 ps with no DRVs and 64% density.

**7 · CTS (CCOpt).** I limited the clock buffers and inverters to `CLKBUFX2–X12` and `CLKINVX2–X12`. CCOpt built 27 clock cells serving 261 REF_CLK sinks and 77 UART_CLK sinks. Insertion delay was 0.35–0.41 ns on REF_CLK, and skew stayed within the 102 ps target on all five skew groups. I then switched to propagated clocks for the post-CTS analysis.

**8 · Post-CTS optimisation.** I fixed max-transition violations by upsizing the drivers, ran hold optimisation, and closed the clock-gate enable path by hand (see below). After that, post-CTS setup was +2 ps on reg2reg and hold was clean apart from 4 ps on five paths, which post-route optimisation removed.

**9 · Routing.** NanoRoute ran timing-driven and SI-driven, with antenna fixing, followed by `ecoRoute -fix_drc`. After routing I switched analysis to on-chip variation with CPPR.

**10 · Post-route optimisation and sign-off.** I ran `optDesign -postRoute`, then `-hold` and `-drv`, inserted fillers and tie cells, then re-checked `verify_drc`, `verifyConnectivity` and the antenna check. Outputs: the PnR netlist, a physical netlist with power/ground for LVS, SPEF (high-effort extraction) and SDF.

## Key engineering problems and how I solved them

**1. 112 DRC "shorts" after routing.** The first `verify_drc` after routing showed 112 violations: 111 metal shorts and 1 parallel-run-length spacing error. Every one was a VDD/VSS special wire on Metal1/Metal2 running into one of my perimeter routing blockages: the follow-pin rails run to the core edge, and the blockages overlapped their ends. I had only used the blockages to keep signal routing off the core edge during placement and routing, so I deleted them with `deleteRouteBlk -all` once routing was done. The re-run `verify_drc` reported **no violations**, and connectivity was still clean.

**2. Closing hold on the clock-gate enable path.** With ideal clocks before CTS, 347 paths failed hold (worst −147 ps). After CTS and `optDesign -postCTS -hold`, only a few reg2reg paths were left at −4 ps. The enable path into the latch-based clock gate (reg2cgate) needed manual work: it was failing by 31 ps before CTS. I added a delay cell on the latch output by hand with `ecoAddRepeater`. The first attempt was rejected because that net was fixed, so I set `setEcoMode -honorFixedNetWire false`, inserted the repeater and upsized it from `DLY1X1` to `DLY3X1`. The reg2cgate hold slack ended at **+11 ps after CTS** and **+16 ps after routing**, with **0 hold violations** across the design.

**3. Max-transition DRVs after CTS.** Four nets broke max transition after CTS (worst −29 ps). I upsized their drivers one by one with `ecoChangeCell` (for example `NAND4X2`, `NAND4BBX2`, `OAI33X2`, `OAI222X2`, `AOI22X2`), ran `refinePlace`, and re-timed after each round until DRVs were zero. Before routing I also marked `BUFX2` as don't-use and swapped the 119 optimiser-inserted `BUFX2` buffers for `BUFX3`. This gave the weakest buffers more drive before routing. The post-route report shows **0 DRVs**.

**4. Placement failure: IMPSP-365.** `checkPlace` reported that some instances use the `CoreSiteDouble` site, but the floorplan only had `CoreSite` rows, so their positions were illegal. I added rows for that site with `createRow -site CoreSiteDouble`, re-ran `refinePlace`, and `checkPlace` came back clean.

**5. MMMC corners that didn't separate setup from hold.** In the original view file, both delay corners used `fast` for early and `slow` for late, so the setup and hold views were really the same mixed corner. During post-route analysis I fixed this with `update_delay_corner`: `worst_corner` is now slow/slow for setup and `best_corner` is fast/fast for hold. I also moved to OCV with CPPR, then re-timed and re-optimised.

**6. Power-grid connectivity.** The first power plan did not pass `verifyConnectivity` cleanly where the follow-pin rails met the edge blockages. I deleted the follow-pins (`editDelete -type Special -shape FOLLOWPIN`), re-ran `sroute` for the core pins, and rebuilt the vias between Metal1 and Metal9 with `editPowerVia`. `verifyConnectivity` was clean after that.

## Known limitations

- **No GDSII and no foundry-deck sign-off.** The run stops at the routed database, netlists, SPEF and SDF. DRC, connectivity and antenna checks are Innovus's own (`verify_drc`, `verifyConnectivity` and its antenna report). I wrote an LVS netlist but did not run Calibre/Pegasus DRC or LVS.
- **One RC corner.** Extraction used a single `typical` RC corner, with no Cbest/Cworst. The cap table in the view file is not the gpdk045 one, so pre-route RC estimates are approximate. Post-route extraction used the gpdk045 QRC tech file.
- **UART_RX_CLK is constrained at ÷ 1.** The real RX divider ratio comes from the prescale setting through `CLKDIV_MUX`. I timed it at the fastest case rather than as separate modes for each prescale value.
- **I/O constraints are incomplete.** `set_driving_cell` is commented out, so inputs have ideal drive, and `RST_N` has no input delay. `check_timing` lists 33 unconstrained endpoints: the first stages of the CDC synchronisers (expected, because of the asynchronous clock groups) and the spare cells.
- **No power sign-off.** The 236 µW figure is Genus's synthesis-time estimate with default switching activity. I did not run post-route power, IR-drop or EM analysis.
- **LEC loose ends.** One golden DFF was not mapped and so not compared. It is most likely a register that synthesis optimised away, but I haven't traced it yet. The dofile's final `report comparison` command is invalid in Conformal 25.20, so I took the pass result from the `compare` summary in the log.
- **No gate-level simulation** with the post-route SDF.

## Tools

| Stage | Tool |
|---|---|
| Synthesis | Cadence Genus Synthesis Solution 25.10 |
| Logical equivalence | Cadence Conformal LEC 25.20 |
| Floorplan → routing → sign-off checks | Cadence Innovus Implementation System 25.10 (CCOpt, NanoRoute) |
| RC extraction / SDF | Innovus extraction (QRC tech, high effort), `write_sdf` |
| PDK | Cadence gpdk045 with `gsclib045` (slow / fast `vdd1v0` libraries) |

## Author

**Saifur Rahman**<br>
B.Sc. in Electrical & Electronic Engineering<br>
Chittagong University of Engineering and Technology (CUET)<br>
<br>
[![LinkedIn](https://img.shields.io/badge/LinkedIn-Saifur%20Rahman-blue?logo=linkedin)](https://www.linkedin.com/in/saifur-rahman-913b8624b/)
[![Email](https://img.shields.io/badge/Email-saifurrahman0428%40gmail.com-f59e0b?logo=gmail&logoColor=white)](mailto:saifurrahman0428@gmail.com)
