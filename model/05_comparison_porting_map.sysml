package LinuxAndroidSimilarityAndPortingMap {
    doc /*
     * Module 5: Cross-Stack Similarity Assessment, P0-a Verified Hardware Telemetry Baseline,
     *           and Atomized Porting Roadmap (P0-a / P0-b / P0-c / P0-opt / P1–P3).
     *
     * v0.2.0 同步 P0-a 实机 RAM-boot 验证数据（7.4.0-rc2-erhai-p0a-dfps+, commit c55e0efd5068，亮度 70%/1433 放电态）：
     *   - 6 档（120/90/60/50/48/30 Hz）全 0 underrun，整机最低放电功耗由 0.906 W (120Hz) 降至 0.169 W (30Hz)；
     *   - 100% 实机证实 dpu_plane.c:140 vtotal*fps 锁死 Family A 5,977,055 kBps；
     *   - 100% 定位 144 Hz 被裁根因：Android 4-LM Quad-Pipe (337 MHz SVS) + 660 MHz TURBO vs Linux 2-LM (需 635.96 MHz) + 575 MHz NOM_L1 封顶。
     */

    private import ScalarValues::*;
    private import StandardViewDefinitions::*;

    /* ==================== 1. P0-a Verified Telemetry Baseline (Real Hardware) ==================== */

    part def RefreshRateTelemetrySample {
        doc /* P0-a 实机单档位 5 秒遥测采样记录（亮度 70% / 1433，放电状态） */
        attribute fpsHz : Integer;
        attribute porchFamily : String;
        attribute underrunCount : Integer = 0;
        attribute mdpClkMHz : Integer = 575;
        attribute qnmMdpAvgBwKbps : Integer;
        attribute qnmMdpPeakBwKbps : Integer default = 800000;
        attribute ddr1708ResidencyPct : Real;
        attribute avgPowerW : Real;
        attribute minPowerW : Real;
    }

    part def P0aVerifiedTelemetryBaseline {
        doc /* P0-a RAM-boot (7.4.0-rc2-erhai-p0a-dfps+ @ c55e0efd5068) 6 档实机遥测与 144 Hz 过滤诊断 */
        attribute kernelBranch : String = "Crisping2536/linux-sm8750 display/erhai-xn242-dfps-7modes";
        attribute commitSha : String = "c55e0efd5068";
        attribute brightnessLevel : Integer = 1433;
        attribute mode144HzDiagnosis : String = "Filtered by dpu_crtc_mode_valid (MODE_CLOCK_HIGH): 2-LM requires 635.96 MHz > 575 MHz NOM_L1 cap (Android 4-LM requires 318 MHz -> 337 MHz SVS, max 660 MHz TURBO)";

        part sample120Hz : RefreshRateTelemetrySample {
            attribute :>> fpsHz = 120;
            attribute :>> porchFamily = "FamilyA";
            attribute :>> qnmMdpAvgBwKbps = 5977055;
            attribute :>> ddr1708ResidencyPct = 68.6;
            attribute :>> avgPowerW = 1.651;
            attribute :>> minPowerW = 0.906;
        }
        part sample90Hz : RefreshRateTelemetrySample {
            attribute :>> fpsHz = 90;
            attribute :>> porchFamily = "FamilyB";
            attribute :>> qnmMdpAvgBwKbps = 4182589;
            attribute :>> ddr1708ResidencyPct = 75.0;
            attribute :>> avgPowerW = 1.428;
            attribute :>> minPowerW = 0.895;
        }
        part sample60Hz : RefreshRateTelemetrySample {
            attribute :>> fpsHz = 60;
            attribute :>> porchFamily = "FamilyA";
            attribute :>> qnmMdpAvgBwKbps = 5977055;
            attribute :>> ddr1708ResidencyPct = 82.6;
            attribute :>> avgPowerW = 1.057;
            attribute :>> minPowerW = 0.353;
        }
        part sample50Hz : RefreshRateTelemetrySample {
            attribute :>> fpsHz = 50;
            attribute :>> porchFamily = "FamilyB";
            attribute :>> qnmMdpAvgBwKbps = 4182589;
            attribute :>> ddr1708ResidencyPct = 98.3;
            attribute :>> avgPowerW = 0.423;
            attribute :>> minPowerW = 0.179;
        }
        part sample48Hz : RefreshRateTelemetrySample {
            attribute :>> fpsHz = 48;
            attribute :>> porchFamily = "FamilyB";
            attribute :>> qnmMdpAvgBwKbps = 4182589;
            attribute :>> ddr1708ResidencyPct = 98.8;
            attribute :>> avgPowerW = 0.863;
            attribute :>> minPowerW = 0.494;
        }
        part sample30Hz : RefreshRateTelemetrySample {
            attribute :>> fpsHz = 30;
            attribute :>> porchFamily = "FamilyA";
            attribute :>> qnmMdpAvgBwKbps = 5977055;
            attribute :>> ddr1708ResidencyPct = 96.6;
            attribute :>> avgPowerW = 0.530;
            attribute :>> minPowerW = 0.169;
        }
    }


    part def P0bVerifiedTelemetryBaseline {
        doc /* P0-b RAM-boot (7.4.0-rc2-p0b-bw+ @ 99dc1281b2d4) 6 档静态 + 3 档动态压测与次级 1708 MHz 地板隔离结论 */
        attribute kernelBranch : String = "Crisping2536/linux-sm8750 display/erhai-dpu-bw-separation";
        attribute commitSha : String = "99dc1281b2d4";
        attribute brightnessLevel : Integer = 1433;
        attribute dynamicStressSummary : String = "60/48/30 Hz 8s fullscreen mpv stress: intf:1/2 underrun = 0/0, zero kernel faults";
        attribute secondaryDdrFloorDiagnosis : String = "DPMS-off (qnm_mdp=0/0, display suspended) still floors DDR at 1708 MHz (75.9%, 547/1353/1555 MHz = 0 ticks); unplugged a600000.usb (dwc3-qcom, udc=not attached) stays active (avg=1M/peak=2.5M, gdsc=256); 1c00000.pcie already has ASPM L0s/L1+L1.2";

        part sample120Hz : RefreshRateTelemetrySample {
            attribute :>> fpsHz = 120;
            attribute :>> porchFamily = "FamilyA";
            attribute :>> qnmMdpAvgBwKbps = 4840095;
            attribute :>> qnmMdpPeakBwKbps = 2596590;
            attribute :>> ddr1708ResidencyPct = 92.0;
            attribute :>> avgPowerW = 1.354;
            attribute :>> minPowerW = 0.744;
        }
        part sample90Hz : RefreshRateTelemetrySample {
            attribute :>> fpsHz = 90;
            attribute :>> porchFamily = "FamilyB";
            attribute :>> qnmMdpAvgBwKbps = 3630071;
            attribute :>> qnmMdpPeakBwKbps = 1817027;
            attribute :>> ddr1708ResidencyPct = 94.7;
            attribute :>> avgPowerW = 1.165;
            attribute :>> minPowerW = 0.929;
        }
        part sample60Hz : RefreshRateTelemetrySample {
            attribute :>> fpsHz = 60;
            attribute :>> porchFamily = "FamilyA";
            attribute :>> qnmMdpAvgBwKbps = 2420047;
            attribute :>> qnmMdpPeakBwKbps = 2596590;
            attribute :>> ddr1708ResidencyPct = 91.8;
            attribute :>> avgPowerW = 0.686;
            attribute :>> minPowerW = 0.112;
        }
        part sample50Hz : RefreshRateTelemetrySample {
            attribute :>> fpsHz = 50;
            attribute :>> porchFamily = "FamilyB";
            attribute :>> qnmMdpAvgBwKbps = 2016706;
            attribute :>> qnmMdpPeakBwKbps = 1817027;
            attribute :>> ddr1708ResidencyPct = 100.0;
            attribute :>> avgPowerW = 0.697;
            attribute :>> minPowerW = 0.204;
        }
        part sample48Hz : RefreshRateTelemetrySample {
            attribute :>> fpsHz = 48;
            attribute :>> porchFamily = "FamilyB";
            attribute :>> qnmMdpAvgBwKbps = 1936038;
            attribute :>> qnmMdpPeakBwKbps = 1817027;
            attribute :>> ddr1708ResidencyPct = 98.3;
            attribute :>> avgPowerW = 0.828;
            attribute :>> minPowerW = 0.291;
        }
        part sample30Hz : RefreshRateTelemetrySample {
            attribute :>> fpsHz = 30;
            attribute :>> porchFamily = "FamilyA";
            attribute :>> qnmMdpAvgBwKbps = 1210023;
            attribute :>> qnmMdpPeakBwKbps = 2596590;
            attribute :>> ddr1708ResidencyPct = 98.7;
            attribute :>> avgPowerW = 0.466;
            attribute :>> minPowerW = 0.087;
        }
    }

    /* ==================== 2. Layer-by-Layer Similarity Scorecard ==================== */

    part def LayerSimilarityEntry {
        doc /* 单层架构相似度评估条目 */
        attribute layerName : String;
        attribute structuralSimilarityPct : Integer;
        attribute activePowerParityPct : Integer;
        attribute sharedBaseline : String;
        attribute primaryDivergence : String;
    }

    part def CrossStackSimilarityScorecard {
        doc /* Android SDE vs Linux drm/msm 显示电源系统四层相似度总评（结构相似度 ~67%，P0-a 后亮屏节能对齐度 ~42%，休眠 ~98%） */
        attribute overallStructuralSimilarityPct : Integer = 67;
        attribute overallActivePowerParityPct : Integer = 50;
        attribute suspendPowerParityPct : Integer = 98;

        part layer1Panel : LayerSimilarityEntry {
            attribute :>> layerName = "Layer 1: Panel Hardware & DSI Link";
            attribute :>> structuralSimilarityPct = 98;
            attribute :>> activePowerParityPct = 70;
            attribute :>> sharedBaseline = "Same XN242 Video Mode LCD (no GRAM, zero-DCS DFPS), Dual-DSI 4-lane, DSC 1.2, 1.3626 GHz bitclk, KTZ8868 BL; P0-a verified 6/7 modes";
            attribute :>> primaryDivergence = "CABC DCS control not exposed; 144 Hz filtered by DPU 2-LM clock cap; BLLP/non-continuous clock flags not yet ported";
        }

        part layer3KernelDriver : LayerSimilarityEntry {
            attribute :>> layerName = "Layer 3: Kernel Display Driver (SDE vs drm/msm)";
            attribute :>> structuralSimilarityPct = 75;
            attribute :>> activePowerParityPct = 55;
            attribute :>> sharedBaseline = "Same Qualcomm DPU 12.0 lineage (sde_encoder_phys_vid <-> dpu_encoder_phys_vid, sde_core_perf <-> dpu_core_perf), both disable CESTA HW sleep";
            attribute :>> primaryDivergence = "2-LM (575 MHz NOM_L1) vs Android 4-LM Quad-Pipe (337 MHz SVS, 660 MHz TURBO); dpu_plane.c vtotal*fps locks avg_bw; no seamless VFP fastset, UIDLE, or LLCC";
        }

        part layer4SocPower : LayerSimilarityEntry {
            attribute :>> layerName = "Layer 4: SoC Power, ICC & LPDDR5X";
            attribute :>> structuralSimilarityPct = 65;
            attribute :>> activePowerParityPct = 32;
            attribute :>> sharedBaseline = "Same qnm_mdp -> qnm_mnoc_hf -> llcc_mc -> ebi ICC path, RPMh DDR OPPs (200..4761 MHz), MDSS GDSC, 99.97% s2idle LPM 0xd4";
            attribute :>> primaryDivergence = "P0-b dropped qnm_mdp avg_bw to 1.21 GB/s @ 30Hz (idle power -12%..-35%), but DPMS-off (qnm_mdp=0/0) proved 1708 MHz DDR floor is held by non-DPU/AOP sources (unplugged dwc3-qcom a600000.usb stuck active)";
        }

        part layer2UserspacePolicy : LayerSimilarityEntry {
            attribute :>> layerName = "Layer 2: Userspace Compositor & Power Policy";
            attribute :>> structuralSimilarityPct = 35;
            attribute :>> activePowerParityPct = 25;
            attribute :>> sharedBaseline = "Both have hardware overlay capability (HWC vs KWIN_USE_OVERLAYS=1), ALS auto-brightness, and closed-loop thermal daemon";
            attribute :>> primaryDivergence = "Linux lacks DisplayModeDirector auto-DFPS, thermal-to-FPS cap link, Firefox direct YUV ViG overlay, and event-driven input boost";
        }
    }

    /* ==================== 3. Atomized Porting Roadmap (P0-a Done -> P0-b Next) ==================== */

    part def PortingWorkPackage {
        doc /* 面向主线 Linux 的显示电源移植工作包 */
        attribute priority : String;
        attribute status : String;
        attribute targetLinuxComponent : String;
        attribute androidReferenceSource : String;
        attribute expectedPowerImpact : String;
    }

    part def PortingRoadmap {
        doc /* 原子化移植路线图：P0 拆分为 P0-a (已完成) -> P0-b (下一站) -> P0-c + P0-opt (144Hz/4-LM) */

        part p0aPanelModes : PortingWorkPackage {
            attribute :>> priority = "P0-a";
            attribute :>> status = "Done (c55e0efd5068, RAM-boot verified 6/7 modes, 0 underrun)";
            attribute :>> targetLinuxComponent = "drivers/gpu/drm/panel/panel-novatek-nt36536.c";
            attribute :>> androidReferenceSource = "dtbo_a qcom,mdss_dsi_panel_XN242_P_D_A0024_vid (7 DFPS modes, zero DCS)";
            attribute :>> expectedPowerImpact = "Verified: min discharge power dropped 0.906 W (120Hz) -> 0.169 W (30Hz); exposed vtotal*fps BW lock";
        }

        part p0bAvgPeakBwSplit : PortingWorkPackage {
            attribute :>> priority = "P0-b";
            attribute :>> status = "Done (99dc1281b2d4, 6 static + 3 dynamic 0 underrun; avg_bw -13%..-80%, idle power -12%..-35%)";
            attribute :>> targetLinuxComponent = "drivers/gpu/drm/msm/disp/dpu1/{dpu_plane.h,dpu_plane.c,dpu_core_perf.c}";
            attribute :>> androidReferenceSource = "sde_core_perf avg_bw (vdisplay*fps) vs peak_bw (vtotal*fps) separation";
            attribute :>> expectedPowerImpact = "High — drops qnm_mdp avg_bw to ~2.70 GB/s (60Hz) and ~1.35 GB/s (30Hz) while preserving peak_bw/mdp_clk to avoid underrun, unlocking DDR < 1708 MHz";
        }


        part p0b2SecondaryDdrFloor : PortingWorkPackage {
            attribute :>> priority = "P0-b2";
            attribute :>> status = "Next (non-DPU blocker isolated by DPMS-off & USB-unplug tests)";
            attribute :>> targetLinuxComponent = "drivers/usb/dwc3/dwc3-qcom.c (a600000.usb runtime PM) + disp_cc_mdss_mdp_clk DPMS-off refcount";
            attribute :>> androidReferenceSource = "Android runtime PM & AOP MC0 floor release below 1708 MHz (547/1353 MHz active)";
            attribute :>> expectedPowerImpact = "High — unlocks DDR < 1708 MHz (547/1353 MHz) so P0-b DPU avg_bw savings translate into full LPDDR5X frequency drop";
        }

        part p0cSeamlessVfpFastset : PortingWorkPackage {
            attribute :>> priority = "P0-c";
            attribute :>> status = "Done (52a94dc77bbf, RAM-boot verified: Family A 120<->60<->30 Hz & Family B 90<->50<->48 Hz 0 modeset / 0 panel_disable / 0 underrun across 48 rapid static+mpv switches, zero-lag qnm_mdp avg_bw sync)";
            attribute :>> targetLinuxComponent = "drm/msm/{msm_atomic,msm_drv,msm_kms} + dpu1/{dpu_crtc,dpu_encoder,dpu_encoder_phys_vid,dpu_hw_intf,dpu_plane,dpu_kms} + dsi/{dsi,dsi_host,dsi_manager}";
            attribute :>> androidReferenceSource = "sde_encoder_phys_vid dfps_immediate_porch_mode_both_hv_porch";
            attribute :>> expectedPowerImpact = "UX enabler — tear-free, flicker-free intra-family VFP switching (120<->60<->30 Hz, 90<->50<->48 Hz) without full modeset";
        }

        part p0opt144HzAndQuadPipe : PortingWorkPackage {
            attribute :>> priority = "P0-opt";
            attribute :>> status = "Decoupled / Evaluative";
            attribute :>> targetLinuxComponent = "dispcc-sm8750.c + sm8750.dtsi mdp_opp_table (660 MHz TURBO) / long-term 4-LM Quad-Pipe";
            attribute :>> androidReferenceSource = "vendor_boot_a clock-max-rate=660 MHz & dtbo_a qcom,display-topology=<4 4 2> (337 MHz SVS)";
            attribute :>> expectedPowerImpact = "660 MHz unlocks 144 Hz on 2-LM (higher voltage); 4-LM Quad-Pipe would lower 120/144 Hz MDP rail from 575 MHz NOM_L1 to 337 MHz SVS";
        }

        part p1UserspaceRateAndThermal : PortingWorkPackage {
            attribute :>> priority = "P1";
            attribute :>> status = "Done (P1-a erhai-input-boost + P1-b erhai-auto-dfps Completed)";
            attribute :>> targetLinuxComponent = "erhai-input-boost (P1-a) + erhai-auto-dfps native Wayland kde_output_management_v2 (P1-b)";
            attribute :>> androidReferenceSource = "vendor/etc/display/thermallevel_to_fps.xml + powerhint.xml + perfboostsconfig.xml + init.kernel.post_boot-sun_default_6_2.sh";
            attribute :>> expectedPowerImpact = "P1-a verified: static idle -29 mW (-6.5%, 0.444->0.415 W), loaded -164 mW (-4.8%), Silver 1789->591 MHz, Prime 1690->1018 MHz, latency 205-305 us";
        }

        part p2ZeroCopyYuvAndCabc : PortingWorkPackage {
            attribute :>> priority = "P2";
            attribute :>> status = "In Progress (P2-a Complete & Live in Production: P2-a1..P2-a3 all verified, Firefox H.264/AV1 1080p30/60 100% plane[70] ViG NV12, 1.576-1.672 W @ 60fps; P2-b XN242 CABC Next)";
            attribute :>> targetLinuxComponent = "drm/msm dpu1 COLOR_ENCODING/COLOR_RANGE (P2-a1 Done) + Firefox DMABufSurfaceYUV/st_ino/CheckForRecycle (P2-a2/a3 Done) + qualcomm-iris-vaapi pool=32 (P2-a3 Done) + KWin 6.6.7 Limited/BT.1886 overlay patch (P2-a3 Done) + panel-novatek-nt36536 CABC sysfs (P2-b Next)";
            attribute :>> androidReferenceSource = "SurfaceFlinger/HWC ViG YUV Overlay + dtbo_a cabc-{off,ui,still,video} DSI LP commands";
            attribute :>> expectedPowerImpact = "Verified (P2-a1..a3): mpv 1080p60 -53.5%..-57.8% vs gpu-next; Firefox BT.709 Limited 100% plane[70] ViG NV12: H.264 1080p30 1.669 W (-31.2%), 1080p60 1.576 W (-19.8%), AV1 1080p30 1.623 W (-5.6%), 1080p60 1.672 W (-16.4%, GPU 160 MHz)";
        }

        part p3DpuUidleAndLlcc : PortingWorkPackage {
            attribute :>> priority = "P3";
            attribute :>> status = "Planned";
            attribute :>> targetLinuxComponent = "drm/msm dpu_core_perf (UIDLE & LLCC quota tuning)";
            attribute :>> androidReferenceSource = "vendor_dlkm_a/lib/modules/msm_drm.ko (sde_core_perf_crtc_update_uidle / _llcc) + DPU12__.xml";
            attribute :>> expectedPowerImpact = "Medium — trims DPU active power and DDR fetch traffic once low-Hz scanout is in place";
        }
    }

    part def P0b2VerifiedTelemetryBaseline {
        doc /*
         * 2026-12-27 OPD2413 (7.4.0-rc2-p0b2-ddr+, RAM-boot, 拔线放电) P0-b2 实机隔离验证基线：
         *   - disp_cc_mdss_mdp_clk (clk_branch2_ops): 息屏 enable_count=0，0 异常；已合入干净分支 power/erhai-ddr-floor-usb-mdpclk。
         *   - a600000.usb (control=auto): 息屏 suspended (usb-ddr=0/0)，USB 重插热插拔恢复通过 (SDP 4926 mV, admitted=1)。
         *   - 息屏基线 (Wi-Fi ON, pcie=1969000): 0.485 W avg (min 0.329 W), DDR 1708 MHz = 100.0%。
         *   - 隔离复现 (Wi-Fi 解绑 + opp_rate_hz=0): ebi@interconnect-1 降至 800,000 kB/s (BWMON 底线)，
         *     qcom_stats/ddr_stats 实机录得 200 MHz (1.16 s) / 547 MHz (1.05 s) / 1353 MHz (1.69 s) 共 3.90 s 驻留；
         *     同负载下比 16M 档省 53 mW (1.700 W -> 1.647 W)。临时 debugfs 旋钮验证完即回退，不合入日常内核。
         *   - 亮屏 6 档 (120/90/60/50/48/30 Hz, 70% 亮度): 全部 12 轮 underrun=0/0，qnm_mdp avg_bw 按刷新率线性缩放
         *     (4,689,100 -> 1,172,275 kB/s)，亮屏扫描期由 DPU + BWMON 主导 DDR (3187-4761 MHz)。
         */
        attribute kernelBranch : String = "power/erhai-ddr-floor-usb-mdpclk (clean clk_branch2_ops only)";
        attribute screenOffBaselinePowerW : String = "0.485 W avg (min 0.329 W) @ 1708 MHz 100%";
        attribute isolatedSubFloorResidency : String = "200 MHz: 1.16s, 547 MHz: 1.05s, 1353 MHz: 1.69s (ebi=800000 kB/s)";
        attribute sixModeUnderrunCount : Integer = 0;
        attribute usbHotplugRegression : String = "PASS (suspended 0/0 -> SDP 4926 mV recovery)";
    }


    part def P1aVerifiedTelemetryBaseline {
        doc /*
         * 2026-12-27 OPD2413 (7.4.0-rc2-erhai-dev-ge87020348141-af979cf31, 拔线放电, 亮度 70%/1433, 120 Hz)
         * P1-a 纯用户态输入驱动 CPU Boost (erhai-input-boost) 实机 A/B 基线：
         *   - 根因：erhai-balanced (tuned.conf) 常驻锁死 scaling_min_freq=1785600/1689600 kHz。
         *   - 实现：单二进制 C epoll 守护进程 (VmRSS 1504 kB, 1 线程, 零轮询)，
         *     idle=384/1017 MHz, boost=1363/1401 MHz (hold 200 ms), tail=960/1209 MHz (tail 100 ms),
         *     coalesce=16 ms, settle=500 ms (规避 tuned 先写 active_profile 后写 sysfs 竞态)。
         *   - 静态亮屏 A/B (Round 3): 0.444 W (Silver 1789 / Prime 1690 MHz) -> 0.415 W (Silver 591 / Prime 1018 MHz), -29 mW (-6.5%)。
         *   - 带负载过渡 (Round 1): 3.394 W -> 3.230 W, -164 mW (-4.8%)。
         *   - 延迟与合并 (ib-probe uinput): boost avg 205-305 us (max 269-471 us), fallback 300 ms, 469 次采样仅 11 次 boost / 68 次 sysfs 写。
         */
        attribute daemonFootprint : String = "C epoll, VmRSS 1504 kB, 1 thread, MemoryMax=16M";
        attribute staticIdlePowerDelta : String = "0.444 W -> 0.415 W (-29 mW / -6.5%)";
        attribute loadedPowerDelta : String = "3.394 W -> 3.230 W (-164 mW / -4.8%)";
        attribute idleResidencyMhz : String = "Silver 1789->591 (556:95.3%), Prime 1690->1018 (1017:100.0%)";
        attribute boostLatencyUs : String = "avg 205-305 us, max 269-471 us, fallback 300 ms";
        attribute rollbackCommand : String = "sudo erhai-input-boost-ctl rollback";
    }


    part def P0cVerifiedTelemetryBaseline {
        doc /*
         * 2026-12-27 OPD2413 (7.4.0-rc2-p0c-vfp+ #3 RAM-boot, 52a94dc77bbf, 音频黑名单生效, 零内核报错)
         * P0-c 同簇无缝 VFP Porch 动态切刷（免完整 Modeset 黑屏）实机基线与关键发现：
         *   - 机制：msm_atomic_check 在 drm_atomic_helper_check_modeset 之后判定同簇纯 VFP 切换
         *     (clock/H-timing/vdisplay/VPW/VBP/flags 一致，仅 vtotal 变化)，清除 mode_changed 并置
         *     cstate->seamless_vfp=true；kickoff 协同写双链路 DSI_TIMING_DB_MODE(0x1e4)=1 ->
         *     REG_DSI_TOTAL.V_TOTAL(保留 DSC H_TOTAL) -> DSI_TIMING_FLUSH(0x1e0)=1 及双 INTF_VSYNC_PERIOD_F0
         *     + CTL_FLUSH 同 VSYNC 锁存，wait_flush 后清 TIMING_DB_MODE=0。
         *   - 零滞后带宽根因修复：主线 dpu_plane.c 仅在 commit 阶段 (dpu_plane_sspp_atomic_update) 重算
         *     plane_fetch_bw，导致无缝切刷时 dpu_core_perf_crtc_check 读到上一帧旧 avg_bw；抽取
         *     dpu_plane_update_bw_clk() 在 dpu_crtc_atomic_check() 阶段即时更新，确保升刷先提带宽、降刷后降带宽。
         *   - 实测 VSYNC (DRM_IOCTL_WAIT_VBLANK, 规避 KWin 静止关 vblank IRQ 假象) 与零滞后 qnm_mdp avg_bw：
         *     Family A: 120.00 Hz (8.33 ms, 4.84 GB/s) <-> 60.00 Hz (16.67 ms, 2.42 GB/s) <-> 30.00 Hz (33.33 ms, 1.21 GB/s)；
         *     Family B: 90.00 Hz (11.11 ms, 3.63 GB/s) <-> 50.00 Hz (20.00 ms, 2.02 GB/s) <-> 48.00 Hz (20.83 ms, 1.94 GB/s)。
         *   - 压测与回归：静态 24 次 + 全屏 mpv (3392x2400@60) 24 次高频同簇往返切换 (250 ms 间隔)，
         *     ftrace 确认 enc_dis/br_dis/panel_dis=0/0/0、dsi_upd=2x、intf_upd=2x，intf:1/2 underrun=0/0；
         *     跨簇 (120<->90 / 30<->48 Hz) 安全回退完整 modeset (underrun=0/0)，DPMS off/on 回归 PASS。
         */
        attribute commitSha : String = "52a94dc77bbf (display/erhai-seamless-vfp-dfps, checkpatch 0/0/0)";
        attribute familyASeamlessMeasured : String = "120.00Hz(8.33ms,4.84GB/s) <-> 60.00Hz(16.67ms,2.42GB/s) <-> 30.00Hz(33.33ms,1.21GB/s)";
        attribute familyBSeamlessMeasured : String = "90.00Hz(11.11ms,3.63GB/s) <-> 50.00Hz(20.00ms,2.02GB/s) <-> 48.00Hz(20.83ms,1.94GB/s)";
        attribute rapidStressResult : String = "48/48 seamless (24 static + 24 fullscreen 3392x2400 mpv @ 250ms), panel/bridge disable=0, underrun=0/0";
        attribute bwSyncFix : String = "dpu_plane_update_bw_clk() in dpu_crtc_atomic_check() eliminates 1-commit avg_bw lag";
        attribute crossFamilyAndDpms : String = "120<->90 / 30<->48 full modeset fallback PASS (0/0 underrun); DPMS off/on + post-DPMS seamless PASS";
    }


    part def P1bVerifiedTelemetryBaseline {
        doc /*
         * 2026-12-27 OPD2413 (7.4.0-rc2-p0c-vfp+ RAM-boot, 拔线放电 72%, 亮度 70%/1433, erhai-input-boost 运行中)
         * P1-b 用户态自动空闲/视频无缝降刷守护进程 (erhai-auto-dfps) 实机闭环基线：
         *   - 通道选型：原生 Wayland kde_output_management_v2 + org_kde_kwin_dpms_manager 持久 socket 切刷
         *     2.20-10.69 ms (均值 ~6.9 ms, 0 fork)，较 kscreen-doctor CLI (93-103 ms) 快 ~15x。
         *   - 轻量实现：单二进制 C epoll 守护进程 (Memory 368-536K, 1 线程, MemoryMax=16M, IDLE_30HZ 零轮询)。
         *   - 场景 1 静态 A/B 15s 整机功耗：固定 120 Hz (VBLANK 8.37 ms, qnm_mdp 4.84 GB/s) avg 3.446 W (min 2.953 W)
         *     -> 自动 30 Hz (VBLANK 33.34 ms, qnm_mdp 1.21 GB/s) avg 2.397 W (min 2.016 W)，省电 -1.048 W (-30.4%) / min -0.937 W (-31.7%)。
         *   - 场景 2 交互拉升与 22 轮压测：30->120 Hz 唤醒 avg 17.29 ms (min 16.49 / max 20.15 / p95 20.10 ms)，
         *     intf:1/2 underrun=0/0，ftrace msm_dsi_seamless_vfp_update=67, drm_panel_disable/enable=0/0。
         *   - 场景 3 60 fps 全屏 mpv 防误降：encoder-0 vsync 活跃度 101% 锁定 MEDIA_60HZ (16.67 ms / 59.97 Hz)，underrun=0/0。
         *   - 场景 4 边界与旧内核安全回归：DPMS off/on、tuned 联动、Family B 90 Hz 让位、pause/rollback 全通过；
         *     重启回日常内核 7.4.0-rc2-erhai-dev 自动检测无 dpu_crtc_check_seamless_vfp 进入 STANDBY (switches=0, wakeups=0, 零闪烁)。
         */
        attribute daemonFootprint : String = "C epoll + native Wayland kde_output_management_v2, 368-536K RAM, 1 thread, MemoryMax=16M";
        attribute channelLatencyMs : String = "native Wayland 2.20-10.69 ms (avg ~6.9 ms) vs kscreen-doctor 93-103 ms";
        attribute staticAbPowerDelta : String = "3.446 W (120Hz) -> 2.397 W (auto 30Hz): -1.048 W (-30.4%) avg, -0.937 W (-31.7%) min";
        attribute wakeupAndStress : String = "30->120Hz avg 17.29 ms (p95 20.10 ms), 22/22 cycles underrun=0/0, panel_disable=0";
        attribute videoGuard60fps : String = "fullscreen 60fps mpv 10s idle -> locked MEDIA_60HZ (16.67 ms / 59.97 Hz, vsync 101%, underrun=0/0)";
        attribute oldKernelStandby : String = "PASS on 7.4.0-rc2-erhai-dev: auto STANDBY (no_dpu_crtc_check_seamless_vfp), switches=0, wakeups=0";
        attribute rollbackCommand : String = "sudo erhai-auto-dfps-ctl rollback";
    }

    /* ==================== Comparison Assembly ==================== */

    part similarityAndPortingModel {
        part p0aTelemetry : P0aVerifiedTelemetryBaseline;
        part p0bTelemetry : P0bVerifiedTelemetryBaseline;
        part p0b2Telemetry : P0b2VerifiedTelemetryBaseline;
        part p0cTelemetry : P0cVerifiedTelemetryBaseline;
        part p1aTelemetry : P1aVerifiedTelemetryBaseline;
        part p1bTelemetry : P1bVerifiedTelemetryBaseline;
        part p2a1Telemetry : P2a1VerifiedTelemetryBaseline;
        part p2a2Telemetry : P2a2VerifiedTelemetryBaseline;
        part p2a3Telemetry : P2a3VerifiedTelemetryBaseline;
        part scorecard : CrossStackSimilarityScorecard;
        part roadmap : PortingRoadmap;
    }

    /* ==================== Spec42 Views ==================== */

    view similarityOverview : GeneralView {
        doc /* Android vs Linux 显示电源系统 P0-a 实测基线、四层相似度与原子化移植路线图 */
        expose LinuxAndroidSimilarityAndPortingMap::**;
    }

    part def P2a1VerifiedTelemetryBaseline {
        doc /*
         * 2026-12-28 OPD2413 (7.4.0-rc2-p2a1-yuv+, RAM-boot, 拔线放电 USB=0, CAP=79%, 恒定亮度 BL=467/2047)
         * P2-a1 DPU COLOR_ENCODING/COLOR_RANGE (e01f6ca37ab4, 1:1 LKML 02049.html) + mpv ViG 硬件 Overlay 实机基线：
         *   - DRM 平面属性：全部 10 个虚拟平面暴露 COLOR_ENCODING (BT.601/BT.709, 默认 BT.601) 与 COLOR_RANGE (Limited/Full, 默认 Limited)。
         *   - KWin 6.6.7 门控根因：colorpipeline.cpp:82 为 Limited 范围插入 ColorClamp、为 bt.1886->gamma2.2 插入 TF 转换，
         *     在无 DRM COLOR_PIPELINE 驱动上阻断直通；使用 --vf=format=colorlevels=full:gamma=gamma2.2 后立即命中 plane[70] (NV12, sspp_0+sspp_1)。
         *   - 纯电池 A/B 功耗 (10 s @ 2 Hz, 全 14 组 underrun=0/0; Idle 30Hz=1.288 W / 60Hz=1.570 W)：
         *     * H.264 1080p30: 1.976 W (gpu-next) -> 1.455 W (dmabuf no-ovl) -> 1.323 W (ViG Ovl, gpu_susp 85.0%, -33.0%)
         *     * H.264 1080p60: 3.978 W (gpu-next) -> 2.219 W (dmabuf no-ovl) -> 1.679 W (ViG Ovl, 251 MHz, -57.8% / -24.3%)
         *     * AV1   1080p30: 2.476 W (gpu-next) -> 1.716 W (dmabuf no-ovl) -> 1.645 W (ViG Ovl, gpu_susp 70.0%, -33.6%)
         *     * AV1   1080p60: 4.325 W (gpu-next) -> 2.651 W (dmabuf no-ovl) -> 2.010 W (ViG Ovl, 242 MHz, -53.5% / -24.2%)
         *   - 边界回归：窗口化硬件缩放 + 30<->60 Hz 动态切刷稳锁 plane[70] NV12 (underrun=0/0)；4K HDR BT.2020 安全回落 plane[46] AR30；
         *     s2idle (rtcwake -m mem -s 8) 唤醒后立即可重新命中 plane[70] NV12。
         */
        attribute kernelBranch : String = "display/dpu-plane-color-props (e01f6ca37ab4, 1:1 LKML 02049.html)";
        attribute vigOverlayPlane : String = "plane[70] NV12 (modifier=0x0, imported=yes, dual ViG sspp_0+sspp_1)";
        attribute h264PowerDelta : String = "1080p30: 1.976->1.323 W (-33.0%, gpu_susp 85%); 1080p60: 3.978->1.679 W (-57.8%)";
        attribute av1PowerDelta : String = "1080p30: 2.476->1.645 W (-33.6%, gpu_susp 70%); 1080p60: 4.325->2.010 W (-53.5%)";
        attribute underrunCount : Integer = 0;
        attribute hdrAndSuspendRegression : String = "PASS (4K BT.2020 -> AR30 GPU fallback; s2idle resume -> ViG NV12 re-latch)";
    }


    part def P2a2VerifiedTelemetryBaseline {
        doc /*
         * 2026-12-28 OPD2413 (7.4.0-rc2-erhai-daily-261228+, 拔线放电 USB=0, CAP=62%, 恒定亮度 BL=467/2047)
         * P2-a2 Firefox DMABufSurfaceYUV 修复 + qualcomm-iris-vaapi#30 对齐 + KWin Gate 2 因果隔离基线：
         *   - qualcomm-iris-vaapi#30: Crisping2536/qualcomm-iris-vaapi main fast-forward 至 60333c4f4f89，
         *     ARM64 原生编译 (163/163) 部署至 /usr/local/lib/iris-vaapi/v4l2_drv_video.so，mpv AV1 ViG Overlay 无回归。
         *   - Firefox 修复: Crisping2536/firefox fix/dmabuf-yuv-plane-modifiers (1aa9311fc376, DMABufSurface.{h,cpp} +111/-27, 0 告警)，
         *     统一多平面 modifier + DRM_FORMAT_MOD_LINEAR 回退 + CreateWlBuffer() 防线；HW VA-API 与 SW 软解对抗
         *     (H.264 432/432f / AV1 275/275f, 双平面统一 QCOM_TILED3 0x500000000000003) 均 0 Protocol Error 4 / 0 underrun。
         *   - Gate 2 三组因果隔离：BT.709 Full + sRGB 在 Firefox NativeLayerWayland 下直接命中 plane[70] (NV12 mod=0x0, 双 ViG sspp_0+sspp_1)；
         *     标准 BT.709 Limited + BT.1886 仅被 KWin 6.6.7 (colorpipeline.cpp:82 ColorClamp + BT.1886->gamma2.2) 拦截并退化为 10-bit AR30 GPU 合成。
         *   - 纯电池 A/B 功耗 (45s @ 2 Hz, NativeLayerWayland OFF AR24 vs ON blocked AR30):
         *     * H.264 1080p30: 2.427 W -> 3.351 W (+38.1%, GPU 170.3->314.1 MHz)
         *     * H.264 1080p60: 1.965 W -> 2.689 W (+36.8%, GPU 160.0->354.2 MHz)
         *     * AV1   1080p30: 1.720 W -> 2.689 W (+56.3%, GPU 160.0->416.6 MHz)
         *     * AV1   1080p60: 1.999 W -> 2.711 W (+35.6%, GPU 160.0->400.5 MHz)
         *   - 生产策略：保留修复后的 libxul.so，pad-linux-fixes.js 暂保持 false/false，待 P2-a3 (KWin 6.6.7) 落地后启用。
         */
        attribute vaapiCommit : String = "Crisping2536/qualcomm-iris-vaapi@60333c4f4f89 (upstream PR #30 merged)";
        attribute firefoxFixCommit : String = "Crisping2536/firefox fix/dmabuf-yuv-plane-modifiers@1aa9311fc376";
        attribute swDecodeStressResult : String = "PASS (H.264 432/432f, AV1 275/275f, unified QCOM_TILED3, 0 ERR4, 0 underrun)";
        attribute gate2DirectHitProof : String = "BT.709 Full + sRGB -> plane[70] NV12 mod=0x0 dual ViG sspp_0+sspp_1 (underrun=0/0)";
        attribute blockedAr30PowerPenalty : String = "+35.6%..+56.3% vs OFF (GPU 160 -> 314-417 MHz) due to KWin colorpipeline.cpp:82 Limited+BT.1886 gate";
        attribute nextAction : String = "P2-a3: KWin 6.6.7 skip ColorClamp on HW COLOR_RANGE=Limited + opt-in SDR BT.1886~gamma2.2 overlay passthrough";
    }


    part def P2a3VerifiedTelemetryBaseline {
        doc /*
         * 2026-12-28 OPD2413 (7.4.0-rc2-erhai-daily-261228+, 拔线放电 USB=0, WLS=0, BL=467/2047, 2 Hz)
         * P2-a3 KWin 6.6.7 + Firefox + qualcomm-iris-vaapi 全链路 ViG Overlay 生产验收基线：
         *   - KWin 6.6.7 (4:6.6.7-0ubuntu0.1+erhai1, apt-mark hold, 原厂回滚包 /var/backups/kwin-stock-6.6.7/):
         *     Crisping2536/kwin-erhai-overlay-patch (c9880b80a6e6) 跳过硬件 COLOR_RANGE=Limited 软件 ColorClamp，
         *     并经 96-kwin-overlay.conf (KWIN_DRM_ALLOW_SDR_BT1886_OVERLAY=1, 默认关闭) 放行 SDR BT.1886~gamma2.2 直通。
         *   - Firefox (Crisping2536/firefox fix/dmabuf-yuv-plane-modifiers @ 0854c46688f6, pad-linux-fixes.js true/true):
         *     FFmpegVideoFramePool 改按内核 DMA-BUF fstat().st_ino (ComputeDMABufKey) 复用，消除 Direct 模式错帧跳动；
         *     NativeLayerWaylandExternal::BorrowExternalBuffer() 缓存命中主动清扫 CheckForRecycle() 且 sMaxWaylandBufferHolders=36。
         *   - qualcomm-iris-vaapi (Crisping2536/qualcomm-iris-vaapi fix/av1-capture-pool-32 @ 4fcbda4cb093, 单测 39/39 PASS):
         *     kUndeclaredSurfaceCount 17->28 (pool=32)，彻底消除 AV1 6-8s exportSurfaceHandle surface sync timeout。
         *   - 纯电池 A/B 实测 (4 路 BT.709 Limited 100% 命中 plane[70], 0 超时, 0 跳帧, underrun=0/0):
         *     * H.264 1080p30: 2.427 W -> 1.669 W (-0.758 W / -31.2%)
         *     * H.264 1080p60: 1.965 W -> 1.576 W (-0.389 W / -19.8%, 低于 mpv 基线 1.679 W)
         *     * AV1   1080p30: 1.720 W (同场 OFF 1.718 W) -> 1.623 W (-0.097 W / -5.6%)
         *     * AV1   1080p60: 1.999 W (同场 OFF 1.981 W) -> 1.672 W (-0.327 W / -16.4%, GPU 191.3->160.0 MHz, 低于 mpv 2.010 W)
         */
        attribute kwinPatchCommit : String = "Crisping2536/kwin-erhai-overlay-patch@c9880b80a6e6 (4:6.6.7-0ubuntu0.1+erhai1)";
        attribute firefoxCommit : String = "Crisping2536/firefox fix/dmabuf-yuv-plane-modifiers@0854c46688f6 (st_ino + CheckForRecycle)";
        attribute vaapiPoolCommit : String = "Crisping2536/qualcomm-iris-vaapi fix/av1-capture-pool-32@4fcbda4cb093 (pool=32, 39/39 PASS)";
        attribute overlayHitRate : String = "100% plane[70] NV12 across H.264/AV1 1080p30/60 BT.709 Limited (0 timeout, 0 jump, underrun=0/0)";
        attribute firefoxPowerMeasured : String = "H.264 1080p30 1.669 W (-31.2%), 1080p60 1.576 W (-19.8%), AV1 1080p30 1.623 W (-5.6%), 1080p60 1.672 W (-16.4%, GPU 160 MHz)";
        attribute productionStatus : String = "GO — Live in daily production (pad-linux-fixes.js true/true, 96-kwin-overlay.conf enabled)";
    }

}
