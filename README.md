# OnePlus Pad 2 Pro (OPD2413 / SM8750) — Linux Daily Kernel Display Power SysML v2 Model (`v1.0.0`)

SysML v2 (**Spec42**) systems engineering model of the **OnePlus Pad 2 Pro (`OPD2413` / `erhai` / SM8750)** Ubuntu 26.04 LTS ARM64 display & power management subsystem, systematically remodeled against the live daily production kernel **`erhai-daily-20261231`** (`7.4.0-rc2-erhai-daily-261231+`, `Crisping2536/linux-sm8750` @ `3df9589c3b1e`) and **`KWin 6.6.7+erhai6`** (`Crisping2536/kwin-erhai-overlay-patch`), aligned **1:1** with the companion Android 15 QTI SDE model ([`Crisping2536/sm8750-display-power-sysml`](https://github.com/Crisping2536/sm8750-display-power-sysml)).

## 1. Prototype Baseline (`v1.0.0` vs. Legacy `yzddmr6` Baseline)

| Dimension | Legacy `yzddmr6` Baseline (`e87020348141`) | Daily Kernel Prototype (`erhai-daily-20261231` @ `3df9589c3b1e`) |
| :--- | :--- | :--- |
| **Refresh Modes (`csot,xn242`)** | 2 modes (`120 / 90 Hz`), full modeset | **6 single-PLL modes** (`120/60/30` Family A + `90/50/48` Family B, calibrated `1,362,553,947 Hz` bitclk, `88 Hz` cross-family pclk delta); `144 Hz` intentionally omitted |
| **Seamless DFPS** | None (full `ALLOW_MODESET` blackout) | **Mainline-aligned 4-patch cross-family H/V Porch fastset** (`drm_bridge`/`drm_panel` + DSI `TIMING_DB_MODE`/`TIMING_FLUSH` + DPU `hw_intf->ops.update_timing()` + `70 ms` rollback) |
| **Rate Arbitration** | Manual `kscreen-doctor` only | **KWin `6.6.7+erhai6` native `DrmSeamlessDrrController`** (10 `Reason` states, `clean_span` cadence matching, zero-wakeup settled `IDLE`, deduplicated `drrStateChanged` D-Bus signal; replaces retired `erhai-auto-dfps.service`) |
| **DPU Perf / BW / Clocks** | `vtotal*fps` AB lock (`5.98 GB/s`), 2-LM `mode_clk` unhalved, 575 MHz cap, `clk_branch2_aon_ops` | **On-demand `atomic_check`**, 32-bit overflow fix, **AB (`1.20x`) vs per-pipe IB (`800 MB/s` floor)** split, **2-LM `mode_clk / num_mixers` halving**, **660 MHz TURBO OPP** (7 levels), **`disp_cc_mdss_mdp_clk` `clk_branch2_ops`** |
| **Zero-Copy Video Pipeline** | Firefox WebRender GPU RGB composition | **100% `plane[70]` dual-ViG `NV12`** fullscreen & windowed underlay (`primary zpos=127`), `COLOR_ENCODING`/`COLOR_RANGE` (BT.601/709), **QSEED4 v3.4 (`H=7/V=3`)**, stale SSPP & `C3_TB` fixes, Z-order inversion guard + **Iris VPU 3.5** FPS ICC / 1.5x AV1 VPP clk / post-boot `15 GB/s -> 1 MB/s` BW restore |
| **CABC & Backlight** | Unimplemented (`exposedCabcModes = 0`) | **`panel-novatek-nt36536` `cabc_mode` sysfs** (`off/ui/still/video`, LP DCS `0x55`) driven by **`erhai-cabc-drr.service`** (`1200 ms` confirm / `5000 ms` hold) -> dual **KTZ8868** I2C×PWM (`BL_CFG1=0xB3`, `PWM2DIG 2047->1897`) |
| **Blank & Suspend Collapse** | `disp_cc_mdss_mdp_clk` AON + `arm-smmu` pinned `gpucc`/`MX` | **DPMS-off `mdp_clk enable_count=0`**, `mdss_gdsc` collapse, **`arm-smmu` `clk_bulk_disable_unprepare()` (`MX` `off-0 (0)`)**, `s2idle` DDR LPM `0xd4` **99.97%** |

## 2. Model File Layout (1:1 Aligned with Android SDE Repo)

| File | Package | Contents & Views |
| :--- | :--- | :--- |
| `model/01_context_opscon.sysml` | `LinuxDisplayPowerContext` | Stakeholders, 4 external systems, `LinuxDisplayPowerSystem` SoI, 4 OpsCon scenarios (`contextOverview`) |
| `model/02_requirements.sysml` | `LinuxDisplayPowerRequirements` | Top-level `R1`–`R5` + 14 `SR_*` requirements across `SR_PANEL/POLICY/DRV/POWER_Baseline` (`requirementsOverview`) |
| `model/03_architecture_icd.sysml` | `LinuxDisplayPowerArchitecture` | 9 `item def`, 5 `port def`, 4 layers, 5 `connect`, 14 `satisfy` allocations (`architectureStructure`, `architectureInterconnection`, `allocationMatrix`) |
| `model/04_behavior_power_flows.sysml` | `LinuxDisplayPowerBehavior` | 6-state `LinuxDisplayPowerStateMachine` + 4 core action flows (`powerStatesView`, `seamlessDfpsFlowView`, `zeroCopyVideoFlowView`, `cabcThermalFlowView`) |
| `model/05_comparison_porting_map.sysml` | `LinuxAndroidSimilarityAndPortingMap` | 6-mode timing bank, pure-battery A/B acceptance telemetry, cross-stack scorecard (~89% structural / ~87% active power / 98% suspend), P0–P3 roadmap (`similarityOverview`) |

## 3. Verified 6-Mode Single-PLL Timing Bank (`csot,xn242`)

Calibrated link bitclk: **`1,362,553,947 Hz`** (4-lane RGB888 dual-DSI, 3:1 DSC 1.2 `8 bpp`, per-link compressed HACT = `566`). Cross-family compressed `pclk` delta = **`88 Hz`** (within `1000 Hz` tolerance in `dsi_host.c`).

| Mode | Family | `.clock` (kHz) | `htotal` | `vtotal` | Per-Link HFP/HSW/HBP | VFP/VSW/VBP | Exact `vrefresh` | 2-LM Raw `mode_clk` |
| :--- | :--- | ---: | ---: | ---: | :--- | :--- | ---: | ---: |
| **120 Hz** *(Pref)* | Family A | `1175011` | `3684` | `2658` | `50 / 32 / 64` | `26 / 2 / 230` | `119.996 Hz` | `540.96 MHz` |
| **60 Hz** | Family A | `1175011` | `3684` | `5316` | `50 / 32 / 64` | `2684 / 2 / 230` | `59.998 Hz` | `540.96 MHz` |
| **30 Hz** | Family A | `1175011` | `3684` | `10632` | `50 / 32 / 64` | `8000 / 2 / 230` | `29.999 Hz` | `540.96 MHz` |
| **90 Hz** | Family B | `959331` | `4292` | `2480` | `210 / 80 / 160` | `26 / 2 / 52` | `90.127 Hz` | `378.50 MHz` |
| **50 Hz** | Family B | `959331` | `4292` | `4464` | `210 / 80 / 160` | `2010 / 2 / 52` | `50.071 Hz` | `378.50 MHz` |
| **48 Hz** | Family B | `959331` | `4292` | `4650` | `210 / 80 / 160` | `2196 / 2 / 52` | `48.068 Hz` | `378.50 MHz` |

## 4. Pure-Battery A/B Acceptance Telemetry (`KWin 6.6.7+erhai5/+erhai6`)

Test conditions: pure battery (`USB=0, WLS=0`), `BL=1085/2047` locked, 1080p H.264 BT.709 Limited in Firefox (`plane[70]` NV12 `100%`), `0/0` underruns across all 13 runs.

| Scenario | Fixed 120 Hz | KWin DRR (+ CABC) | Delta vs 120 Hz | Active Hz / MDP Clk / `qnm_mdp` AB |
| :--- | ---: | ---: | ---: | :--- |
| Desktop Idle (`cabc=off`) | `2.753 W` | `1.729 W` | **-37.2%** (`-1.024 W`) | `30.00 Hz` / `575 MHz` / `1.21 GB/s` |
| `23.976p` Fullscreen + `cabc=video` | `2.959 W` | `1.850 W` | **-37.5%** (`-1.109 W`) | `48.08 Hz` / `417 MHz` / `2.17 GB/s` (`PWM2DIG=1900`) |
| `30p` Fullscreen + `cabc=video` | `2.718 W` | `1.719 W` | **-36.7%** (`-0.998 W`) | `30.00 Hz` / `575 MHz` / `1.36 GB/s` (`PWM2DIG=1897`) |
| `60p` Fullscreen (`cabc=off`) | `2.730 W` | `2.126 W` | **-22.1%** (`-0.604 W`) | `60.03 Hz` / `575 MHz` / `2.72 GB/s` |

## 5. Remaining Open Gaps vs. Android 15 QTI SDE

1. **`144 Hz` panel mode entry**: Omitted from `csot_xn242_modes[]` at HEAD `3df9589c3b1e` (even though `660 MHz` TURBO OPP is now present).
2. **Thermal-to-FPS cap (`SR_POLICY_02`)**: `erhai-thermal.service` is not yet wired to cap KWin DRR's upper refresh rate.
3. **DPU `atomic_check` aggregate lag**: `dpu_core_perf_aggregate()` still reads `tmp_crtc->state` (1-commit lag on BW limit validation).
4. **DPU `UIDLE`, `LLCC` display quota, `4-LM` Quad-Pipe (`P3`)**: Not yet ported to mainline `drm/msm`.
5. **Hardware ESD polling & upstream CABC DRM property**: CABC is currently a downstream DSI sysfs ABI (`cabc_mode`), and hardware ESD polling is not implemented.

## 6. Validation

```bash
spec42 check model --warnings-as-errors
```
