package LinuxAndroidSimilarityAndPortingMap {
    doc /*
     * 05_comparison_porting_map.sysml
     * =========================================================================
     * 基于日常生产内核 erhai-daily-20261231 (3df9589c3b1e, 7.4.0-rc2-erhai-daily-261231+)
     * 与 KWin 6.6.7+erhai6 实测数据重构的 Linux vs. Android 15 QTI SDE
     * 跨栈相似度评分卡、6 档单 PLL 时序表、纯电池 A/B 验收基线及已闭环/待补齐移植路线图。
     */

    private import ScalarValues::*;
    private import StandardViewDefinitions::*;

    // =========================================================================
    // 1. 通用数据结构定义 (Timing / Telemetry / Scorecard / Roadmap)
    // =========================================================================
    part def PanelTimingModeEntry {
        attribute nominalHz : Integer;
        attribute exactVrefreshHz : Real;
        attribute porchFamily : String;
        attribute modeClockKHz : Integer;
        attribute hTotal : Integer;
        attribute vTotal : Integer;
        attribute perLinkPorchH : String;
        attribute porchV : String;
        attribute linkCompPclkHz : Real;
        attribute twoLmRawModeClkMHz : Real;
    }

    part def BatteryAcceptanceSample {
        attribute scenario : String;
        attribute fixed120HzPowerW : Real;
        attribute kwinDrrPowerW : Real;
        attribute deltaPowerPct : Real;
        attribute activeHz : Real;
        attribute mdpClkMHz : Integer;
        attribute qnmMdpAvgBwGBps : Real;
        attribute cabcMode : String;
        attribute underrunCount : Integer = 0;
    }

    part def LayerSimilarityEntry {
        attribute layerName : String;
        attribute structuralSimilarityPct : Integer;
        attribute powerParityPct : Integer;
        attribute androidReference : String;
        attribute linuxDailyImplementation : String;
        attribute remainingGap : String;
    }

    part def PortingWorkPackage {
        attribute priority : String;
        attribute title : String;
        attribute status : String;
        attribute commitsOrArtifacts : String;
        attribute verifiedImpact : String;
    }

    // =========================================================================
    // 2. 日常内核 erhai-daily-20261231 验证基线 (6 档时序 + 纯电池 A/B 验收)
    // =========================================================================
    part def Daily261231VerifiedBaseline {
        doc /*
         * 2026-12-31 日常生产基线实证：
         * - 内核：Crisping2536/linux-sm8750 branch erhai-daily-20261231 @ 3df9589c3b1e (29 commits on main e87020348141)
         * - 合成器：kwin-wayland 4:6.6.7-0ubuntu0.1+erhai6 (quilt 0003-0009)
         * - CABC 守护：erhai-cabc-drr.service (架构 B1+，取代已停用 erhai-auto-dfps.service)
         * - 单 PLL 恒定 bitclk=1,362,553,947 Hz，跨族压缩 pclk 差 88 Hz (容差 1000 Hz)，全部 13 轮 A/B 测试 0/0 underrun。
         */
        attribute kernelVersion : String = "7.4.0-rc2-erhai-daily-261231+";
        attribute kernelCommit : String = "3df9589c3b1e";
        attribute kwinPackage : String = "4:6.6.7-0ubuntu0.1+erhai6";
        attribute calibratedBitclkHz : Integer = 1362553947;
        attribute mdpOppTableMHz : String = "156 / 207 / 337 / 417 / 532 / 575 / 660 (TURBO)";
        attribute irisBootBwDropKbps : String = "15,000,000 -> 1,000 (idle) or active instance sum";
        attribute armSmmuBlankMxState : String = "off-0 (0)";

        part mode120Hz : PanelTimingModeEntry {
            attribute :>> nominalHz = 120;
            attribute :>> exactVrefreshHz = 119.996;
            attribute :>> porchFamily = "Family A (Preferred)";
            attribute :>> modeClockKHz = 1175011;
            attribute :>> hTotal = 3684;
            attribute :>> vTotal = 2658;
            attribute :>> perLinkPorchH = "50/32/64";
            attribute :>> porchV = "26/2/230";
            attribute :>> linkCompPclkHz = 227092245.4;
            attribute :>> twoLmRawModeClkMHz = 540.96;
        }

        part mode60Hz : PanelTimingModeEntry {
            attribute :>> nominalHz = 60;
            attribute :>> exactVrefreshHz = 59.998;
            attribute :>> porchFamily = "Family A";
            attribute :>> modeClockKHz = 1175011;
            attribute :>> hTotal = 3684;
            attribute :>> vTotal = 5316;
            attribute :>> perLinkPorchH = "50/32/64";
            attribute :>> porchV = "2684/2/230";
            attribute :>> linkCompPclkHz = 227092245.4;
            attribute :>> twoLmRawModeClkMHz = 540.96;
        }

        part mode30Hz : PanelTimingModeEntry {
            attribute :>> nominalHz = 30;
            attribute :>> exactVrefreshHz = 29.999;
            attribute :>> porchFamily = "Family A";
            attribute :>> modeClockKHz = 1175011;
            attribute :>> hTotal = 3684;
            attribute :>> vTotal = 10632;
            attribute :>> perLinkPorchH = "50/32/64";
            attribute :>> porchV = "8000/2/230";
            attribute :>> linkCompPclkHz = 227092245.4;
            attribute :>> twoLmRawModeClkMHz = 540.96;
        }

        part mode90Hz : PanelTimingModeEntry {
            attribute :>> nominalHz = 90;
            attribute :>> exactVrefreshHz = 90.127;
            attribute :>> porchFamily = "Family B";
            attribute :>> modeClockKHz = 959331;
            attribute :>> hTotal = 4292;
            attribute :>> vTotal = 2480;
            attribute :>> perLinkPorchH = "210/80/160";
            attribute :>> porchV = "26/2/52";
            attribute :>> linkCompPclkHz = 227092333.6;
            attribute :>> twoLmRawModeClkMHz = 378.50;
        }

        part mode50Hz : PanelTimingModeEntry {
            attribute :>> nominalHz = 50;
            attribute :>> exactVrefreshHz = 50.071;
            attribute :>> porchFamily = "Family B";
            attribute :>> modeClockKHz = 959331;
            attribute :>> hTotal = 4292;
            attribute :>> vTotal = 4464;
            attribute :>> perLinkPorchH = "210/80/160";
            attribute :>> porchV = "2010/2/52";
            attribute :>> linkCompPclkHz = 227092333.6;
            attribute :>> twoLmRawModeClkMHz = 378.50;
        }

        part mode48Hz : PanelTimingModeEntry {
            attribute :>> nominalHz = 48;
            attribute :>> exactVrefreshHz = 48.068;
            attribute :>> porchFamily = "Family B";
            attribute :>> modeClockKHz = 959331;
            attribute :>> hTotal = 4292;
            attribute :>> vTotal = 4650;
            attribute :>> perLinkPorchH = "210/80/160";
            attribute :>> porchV = "2196/2/52";
            attribute :>> linkCompPclkHz = 227092333.6;
            attribute :>> twoLmRawModeClkMHz = 378.50;
        }

        part abDesktopIdle : BatteryAcceptanceSample {
            attribute :>> scenario = "Desktop Idle (BL=1085/2047, pure battery)";
            attribute :>> fixed120HzPowerW = 2.753;
            attribute :>> kwinDrrPowerW = 1.729;
            attribute :>> deltaPowerPct = -37.2;
            attribute :>> activeHz = 30.00;
            attribute :>> mdpClkMHz = 575;
            attribute :>> qnmMdpAvgBwGBps = 1.21;
            attribute :>> cabcMode = "off (A/B isolated)";
        }

        part abVideo24pCabc : BatteryAcceptanceSample {
            attribute :>> scenario = "1080p 23.976p Fullscreen NV12 plane[70] + cabc=video";
            attribute :>> fixed120HzPowerW = 2.959;
            attribute :>> kwinDrrPowerW = 1.850;
            attribute :>> deltaPowerPct = -37.5;
            attribute :>> activeHz = 48.08;
            attribute :>> mdpClkMHz = 417;
            attribute :>> qnmMdpAvgBwGBps = 2.17;
            attribute :>> cabcMode = "video (PWM2DIG=1900)";
        }

        part abVideo30pCabc : BatteryAcceptanceSample {
            attribute :>> scenario = "1080p 30p Fullscreen NV12 plane[70] + cabc=video";
            attribute :>> fixed120HzPowerW = 2.718;
            attribute :>> kwinDrrPowerW = 1.719;
            attribute :>> deltaPowerPct = -36.7;
            attribute :>> activeHz = 30.00;
            attribute :>> mdpClkMHz = 575;
            attribute :>> qnmMdpAvgBwGBps = 1.36;
            attribute :>> cabcMode = "video (PWM2DIG=1897)";
        }

        part abVideo60p : BatteryAcceptanceSample {
            attribute :>> scenario = "1080p 60p Fullscreen NV12 plane[70]";
            attribute :>> fixed120HzPowerW = 2.730;
            attribute :>> kwinDrrPowerW = 2.126;
            attribute :>> deltaPowerPct = -22.1;
            attribute :>> activeHz = 60.03;
            attribute :>> mdpClkMHz = 575;
            attribute :>> qnmMdpAvgBwGBps = 2.72;
            attribute :>> cabcMode = "off (A/B isolated)";
        }
    }

    // =========================================================================
    // 3. 跨栈相似度评分卡 (Linux 日常内核 vs. Android 15 QTI SDE)
    // =========================================================================
    part def CrossStackSimilarityScorecard {
        doc /*
         * 工程对齐评估 (基于 erhai-daily-20261231 + KWin 6.6.7+erhai6 实证，较 yzddmr6 基线大幅跃升)：
         * 结构相似度由基线 67% 升至 ~89%，亮屏功耗对齐度由基线 ~42-50% 升至 ~87%，休眠功耗对齐度维持 98%。
         */
        attribute overallStructuralSimilarityPct : Integer = 89;
        attribute overallActivePowerParityPct : Integer = 87;
        attribute suspendPowerParityPct : Integer = 98;

        part layer1Panel : LayerSimilarityEntry {
            attribute :>> layerName = "Layer 1: Panel & Backlight Hardware (XN242 + KTZ8868)";
            attribute :>> structuralSimilarityPct = 98;
            attribute :>> powerParityPct = 92;
            attribute :>> androidReference = "7-mode H/V Porch single-PLL + CABC (off/ui/still/video) + dual KTZ8868 I2C x PWM";
            attribute :>> linuxDailyImplementation = "6-mode H/V Porch single-PLL (1,362,553,947 Hz) + XN242 CABC sysfs + dual KTZ8868 BL_CFG1=0xB3";
            attribute :>> remainingGap = "144 Hz mode omitted at HEAD; no hardware ESD recovery polling thread";
        }

        part layer2UserspacePolicy : LayerSimilarityEntry {
            attribute :>> layerName = "Layer 2: Userspace Policy & Compositor";
            attribute :>> structuralSimilarityPct = 80;
            attribute :>> powerParityPct = 85;
            attribute :>> androidReference = "SurfaceFlinger VSync/RefreshRateSelector + HWC YUV overlay + Oplus CABC/Thermal FPS cap";
            attribute :>> linuxDailyImplementation = "KWin 6.6.7+erhai6 native Seamless DRR (10 Reasons) + plane[70] ViG NV12 overlay/underlay + erhai-cabc-drr + erhai-input-boost";
            attribute :>> remainingGap = "erhai-thermal -> KWin DRR FPS cap unlinked (SR_POLICY_02); wp_content_frame_rate_v1 explicit client hints reserved";
        }

        part layer3KernelDriver : LayerSimilarityEntry {
            attribute :>> layerName = "Layer 3: Kernel Display Driver (DPU12 + DSI 6G + DISPCC)";
            attribute :>> structuralSimilarityPct = 90;
            attribute :>> powerParityPct = 88;
            attribute :>> androidReference = "QTI SDE 4-LM Quad-Pipe + H/V Porch DFPS + AB/IB + 660 MHz TURBO + ViG QSEED4 + UIDLE";
            attribute :>> linuxDailyImplementation = "drm/msm 2-LM + mainline 4-patch cross-family seamless HV-Porch + AB/IB split + 2-LM mode_clk halving + 660 MHz TURBO + ViG CSC/QSEED4 v3.4 + clk_branch2_ops";
            attribute :>> remainingGap = "4-LM Quad-Pipe / UIDLE / LLCC quota tuning unported; dpu_core_perf_aggregate() 1-commit lag; CABC sysfs not DRM property";
        }

        part layer4SocPower : LayerSimilarityEntry {
            attribute :>> layerName = "Layer 4: SoC Power, ICC & Memory Subsystem";
            attribute :>> structuralSimilarityPct = 88;
            attribute :>> powerParityPct = 85;
            attribute :>> androidReference = "RPMh scaled qnm_mdp + Iris dynamic ICC + MDSS GDSC + MX/CX collapse + s2idle DDR LPM";
            attribute :>> linuxDailyImplementation = "qnm_mdp 1.21-2.72 GB/s scaling + Iris post-boot BW restore + disp_cc_mdss_mdp_clk gating + arm-smmu unprepare (MX off-0) + 99.97% s2idle LPM";
            attribute :>> remainingGap = "Active Wi-Fi (WCN7850 PCIe) still holds 1708 MHz DDR floor; no LLCC dynamic display cache quota";
        }
    }

    // =========================================================================
    // 4. 移植与演进路线图 (PortingRoadmap — 已闭环与待补齐项)
    // =========================================================================
    part def PortingRoadmap {
        doc /* 完整追踪 P0-P3 路线图在 erhai-daily-20261231 中的真实落地状态与剩余开放项。 */

        part p0aPanelModes : PortingWorkPackage {
            attribute :>> priority = "P0-a";
            attribute :>> title = "XN242 6-mode Single-PLL Timing Bank (120/60/30 + 90/50/48 Hz)";
            attribute :>> status = "Done (Live in erhai-daily-20261231)";
            attribute :>> commitsOrArtifacts = "7706b66af52e + fa6836044bab (panel-novatek-nt36536.c)";
            attribute :>> verifiedImpact = "Calibrated 1,362,553,947 Hz bitclk, 88 Hz cross-family pclk delta, 0 underruns";
        }

        part p0bAvgPeakBwSplit : PortingWorkPackage {
            attribute :>> priority = "P0-b";
            attribute :>> title = "DPU On-Demand atomic_check + AB/IB Split + 2-LM Halving + 660 MHz TURBO OPP";
            attribute :>> status = "Done (Live in erhai-daily-20261231)";
            attribute :>> commitsOrArtifacts = "d3bacf09a575 / 7e52b6996f1b / d5374eb4a7f5 / e78b5ea6c9ef / 4bdbe20e18ec";
            attribute :>> verifiedImpact = "30 Hz qnm_mdp avg_bw=1.21 GB/s, 2-LM mode_clk halved (540.96/378.5 MHz), 4K60 612.4 MHz ViG unlocked";
        }

        part p0b2SecondaryDdrFloor : PortingWorkPackage {
            attribute :>> priority = "P0-b2";
            attribute :>> title = "disp_cc_mdss_mdp_clk Gating + arm-smmu MX/CX Collapse + Iris Post-Boot BW Restore + USB Autosuspend";
            attribute :>> status = "Done (Live in erhai-daily-20261231)";
            attribute :>> commitsOrArtifacts = "2f0e503e3bdb / d1e1548e7fee / 3df9589c3b1e / 90-erhai-usb-autosuspend.rules";
            attribute :>> verifiedImpact = "DPMS-off mdp_clk enable_count=0 & MX rail off-0 (0); eliminates Iris 15 GB/s 4224 MHz DDR boot pin";
        }

        part p0cSeamlessVfpFastset : PortingWorkPackage {
            attribute :>> priority = "P0-c";
            attribute :>> title = "Mainline-Aligned Cross-Family Seamless H/V Porch Fastset (No ALLOW_MODESET)";
            attribute :>> status = "Done (Live in erhai-daily-20261231)";
            attribute :>> commitsOrArtifacts = "1f684362ba8c / 9756501d5245 / e03cabde9c94 / fa6836044bab";
            attribute :>> verifiedImpact = "Zero-blackout intra- & cross-family switching across 120/90/60/50/48/30 Hz with 70 ms rollback safety";
        }

        part p1UserspaceRateAndThermal : PortingWorkPackage {
            attribute :>> priority = "P1";
            attribute :>> title = "KWin Native Seamless DRR (+erhai5/+erhai6) + erhai-input-boost (P1-a); Thermal->FPS Cap Open";
            attribute :>> status = "Substantially Done (P1-a & Native DRR Live; SR_POLICY_02 Thermal->FPS Cap Open)";
            attribute :>> commitsOrArtifacts = "kwin-erhai-overlay-patch 0007/0008/0009 (+erhai6) + erhai-input-boost.service (retired erhai-auto-dfps)";
            attribute :>> verifiedImpact = "Pure-battery idle 1.729 W (-37.2% vs 120 Hz), 0 spurious D-Bus signals, 0 periodic idle wakeups";
        }

        part p2ZeroCopyYuvAndCabc : PortingWorkPackage {
            attribute :>> priority = "P2";
            attribute :>> title = "Zero-Copy ViG NV12 Overlay/Underlay (P2-a) + XN242 CABC & erhai-cabc-drr (P2-b)";
            attribute :>> status = "Done (Live in erhai-daily-20261231)";
            attribute :>> commitsOrArtifacts = "6f34bd08fdda / 1b21166c5690 / aefd4f44390a / 22d4d980c441 / e0b65e9f8d19 / kwin 0003-0006 / erhai-cabc-drr.service";
            attribute :>> verifiedImpact = "100% plane[70] NV12 hit rate; 23.976p+CABC 1.850 W (-37.5%), 30p+CABC 1.719 W (-36.7%), 0/0 underruns";
        }

        part p0opt144HzAndQuadPipe : PortingWorkPackage {
            attribute :>> priority = "P0-opt";
            attribute :>> title = "144 Hz Panel Mode Entry & 4-LM Quad-Pipe Evaluation";
            attribute :>> status = "Open / Evaluative (660 MHz TURBO OPP now available, 144 Hz mode entry still omitted)";
            attribute :>> commitsOrArtifacts = "Future panel-novatek-nt36536.c 144 Hz entry + optional 4-LM evaluation";
            attribute :>> verifiedImpact = "Restores 7/7 stock DFPS parity (144 Hz); 4-LM optional for lower SVS clock corner";
        }

        part p3DpuUidleAndLlcc : PortingWorkPackage {
            attribute :>> priority = "P3";
            attribute :>> title = "DPU UIDLE, LLCC Quota Tuning, aggregate() Lag Fix, Hardware ESD & Upstream DRM CABC Property";
            attribute :>> status = "Open / Planned";
            attribute :>> commitsOrArtifacts = "Future upstream drm/msm & drm_connector CABC property work";
            attribute :>> verifiedImpact = "Closes final ~10-13% active power parity gap vs Android QTI SDE";
        }
    }

    // =========================================================================
    // 5. 顶层装配体与 Spec42 视图
    // =========================================================================
    part similarityAndPortingModel {
        part daily261231Baseline : Daily261231VerifiedBaseline;
        part scorecard : CrossStackSimilarityScorecard;
        part roadmap : PortingRoadmap;
    }

    view similarityOverview : GeneralView {
        doc /* Spec42 总览视图：erhai-daily-20261231 实证基线、跨栈相似度评分卡与 P0-P3 路线图。 */
        expose similarityAndPortingModel::**;
    }
}
