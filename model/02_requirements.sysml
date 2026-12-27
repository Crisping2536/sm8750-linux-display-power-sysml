package LinuxDisplayPowerRequirements {
    doc /*
     * Module 2: Requirements & Measured Current Baseline (MOP / TPM) — Ubuntu Mainline Linux.
     *
     * v0.2.0 同步 P0-a 实机 RAM-boot 验证结果（Crisping2536/linux-sm8750 display/erhai-xn242-dfps-7modes @ c55e0efd5068）：
     *   - 6 档模式（120/90/60/50/48/30 Hz）全部 0 underrun 点亮；
     *   - 144 Hz 因主线 2-LM (需 635.96 MHz) > mdp_opp_table 封顶 575 MHz (NOM_L1) 被 dpu_crtc_mode_valid 裁为 MODE_CLOCK_HIGH；
     *   - 实机 100% 证实 dpu_plane.c vtotal*fps 缺陷：Family A 120/60/30 Hz 全锁定 5,977,055 kBps，Family B 90/50/48 Hz 4,182,589 kBps，全 6 档 DDR 仍钉在 1708 MHz (68.6%-98.8%)。
     */

    private import ScalarValues::*;
    private import StandardViewDefinitions::*;

    /* ==================== 1. Top-Level System Requirements (与 Android R1–R5 对齐) ==================== */

    requirement def R1_SeamlessMultiRateVideoDfps {
        doc /* R1 [Partial→P0-c Done]：P0-a 跑通 6 档，P0-c (52a94dc77bbf) 已实机闭环同簇无缝 VFP 切刷（Family A 120↔60↔30 Hz 与 Family B 90↔50↔48 Hz 零黑屏/零 modeset/零 underrun，跨簇安全回退完整 modeset）；仅 144 Hz 仍待 P0-opt。 */
        attribute currentStatus : String = "Partial (P0-a: 6/7 modes, full modeset)";
    }

    requirement def R2_DynamicDpuBandwidthAndClockScaling {
        doc /* R2 [Gap]：P0-a 实机证实 dpu_plane.c:140 使用 vtotal*fps 算 avg_bw，致 30/60/120 Hz 全锁 5,977,055 kBps，全 6 档 DDR 仍钉在 1708 MHz（待 P0-b）。 */
        attribute currentStatus : String = "Gap (P0-b target)";
    }

    requirement def R3_ZeroCopyVideoOverlayPath {
        doc /* R3 [Partial]：KWin 已启用 KWIN_USE_OVERLAYS=1（RGB Overlay 有效），但 Firefox 因多平面 YUV modifier 冲突被迫关闭 NativeLayerWayland 走 GPU 转 RGB。 */
        attribute currentStatus : String = "Partial";
    }

    requirement def R4_ClosedLoopThermalAndBacklightControl {
        doc /* R4 [Partial]：已有 erhai-kded ALS 自动背光与 erhai-thermal 机身温控，但尚未联动温控降刷与面板 CABC。 */
        attribute currentStatus : String = "Partial";
    }

    requirement def R5_CleanBlankAndSuspendPowerCollapse {
        doc /* R5 [Satisfied]：熄屏与 s2idle 休眠断电正常，实测 DDR LPM 0xd4 驻留率 99.97%（~0.3%/h）。 */
        attribute currentStatus : String = "Satisfied";
    }

    /* ==================== 2. Subsystem Requirements (Measured Linux Baseline + P0-a) ==================== */

    package SR_PANEL_Baseline {
        requirement def SR_PANEL_01_DualDsiVideoModeDsc {
            doc /* SR-PANEL-01 [Satisfied]：panel-novatek-nt36536 (csot,xn242) 已点亮双路 4-lane DSI Video Mode 3392x2400 + DSC 1.2，byte0_clk 170.32 MHz（bitclk 1.3626 GHz）。 */
            attribute currentStatus : String = "Satisfied";
            attribute totalWidthPx : Integer = 3392;
            attribute activeHeightPx : Integer = 2400;
            attribute dsiLinkCount : Integer = 2;
            attribute measuredBitclkHz : Integer = 1362596336;
            require constraint { totalWidthPx == 3392 and activeHeightPx == 2400 and dsiLinkCount == 2 }
        }

        requirement def SR_PANEL_02_ConstantBitclkHvPorchDfps {
            doc /* SR-PANEL-02 [Partial]：日常基线 2 档（120/90 Hz）；P0-a 分支 c55e0efd5068 已补全 7 档并实机验证 6 档 0 underrun（144 Hz 被 DPU 575 MHz 封顶过滤）。 */
            attribute currentStatus : String = "Partial (P0-a verified 6/7 modes)";
            attribute dailyModeCount : Integer = 2;
            attribute p0aVerifiedModeCount : Integer = 6;
            attribute targetModeCount : Integer = 7;
            attribute p0aCommit : String = "c55e0efd5068";
            require constraint { p0aVerifiedModeCount == 6 and targetModeCount == 7 }
        }

        requirement def SR_PANEL_03_ExternalKtz8868Backlight {
            doc /* SR-PANEL-03 [Satisfied]：/sys/class/backlight/backlight 已接入外部 KTZ8868 IC，max_brightness = 2047，由 erhai-kded ALS 控制。 */
            attribute currentStatus : String = "Satisfied";
            attribute blMaxLevel : Integer = 2047;
            require constraint { blMaxLevel == 2047 }
        }

        requirement def SR_PANEL_04_CabcContentAdaptiveBacklight {
            doc /* SR-PANEL-04 [Gap]：panel-novatek-nt36536 尚未暴露 CABC（off/ui/still/video）DSI LP 控制接口。 */
            attribute currentStatus : String = "Gap";
            attribute exposedCabcModes : Integer = 0;
            require constraint { exposedCabcModes == 0 }
        }
    }

    package SR_POLICY_Baseline {
        requirement def SR_POLICY_01_ContentAndTouchRateArbitration {
            doc /* SR-POLICY-01 [Gap]：KWin Wayland 当前无触控空闲降刷与视频帧率自动匹配策略，Vrr: incapable。 */
            attribute currentStatus : String = "Gap";
            attribute activeRefreshHz : Integer = 120;
            attribute vrrCapable : Boolean = false;
            require constraint { vrrCapable == false }
        }

        requirement def SR_POLICY_02_ThermalLevelToFpsCap {
            doc /* SR-POLICY-02 [Gap]：erhai-thermal 仅调 CPU/GPU/充电档位，未向 KWin/DRM 下发温控刷新率上限。 */
            attribute currentStatus : String = "Gap";
            attribute thermalFpsLinkEnabled : Boolean = false;
            require constraint { thermalFpsLinkEnabled == false }
        }

        requirement def SR_POLICY_03_ZeroCopyOverlayRouting {
            doc /* SR-POLICY-03 [Partial]：KWin 已启用 KWIN_USE_OVERLAYS=1，但 Firefox 关闭了 webrender.compositor 导致 YUV 需先 GPU 转 RGB 再走 Overlay。 */
            attribute currentStatus : String = "Partial";
            attribute kwinOverlaysEnabled : Boolean = true;
            attribute firefoxDirectYuvOverlay : Boolean = false;
            require constraint { kwinOverlaysEnabled == true and firefoxDirectYuvOverlay == false }
        }
    }

    package SR_DRV_Baseline {
        requirement def SR_DRV_01_ImmediateHvPorchUpdate {
            doc /* SR-DRV-01 [Verified — P0-c]：已在 drm/msm 实现双链路 DSI 6G v2.2+ TIMING_DB_MODE/TIMING_FLUSH 与 DPU INTF_VSYNC_PERIOD_F0 + CTL_FLUSH 同 VSYNC 原子切刷，及 dpu_crtc_atomic_check 零滞后 qnm_mdp avg_bw 同步（52a94dc77bbf）。 */
            attribute currentStatus : String = "Gap";
        }

        requirement def SR_DRV_02_DynamicCorePerfBwAndClk {
            doc /* SR-DRV-02 [Partial]：主线 2-LM 拓扑 + 575 MHz (NOM_L1) 上限致 120 Hz 跑 575 MHz（Android 4-LM 仅 337 MHz SVS）且 144 Hz (需 635.96 MHz) 被裁；dpu_plane.c vtotal*fps 锁死 avg_bw。 */
            attribute currentStatus : String = "Partial";
            attribute displayTopology : String = "2-LM / 2-DSC / 2-INTF";
            attribute measuredMdpClkHz : Integer = 575000000;
            attribute mdpMaxOppMHz : Integer = 575;
            attribute required144HzClkMHz : Real = 635.96;
            attribute vtotalFpsAvgBwDefect : Boolean = true;
            attribute uidleSupported : Boolean = false;
            attribute llccPerfUpdateSupported : Boolean = false;
            require constraint { measuredMdpClkHz == 575000000 and mdpMaxOppMHz == 575 }
        }

        requirement def SR_DRV_03_CestaHwSleepDisabledGuard {
            doc /* SR-DRV-03 [Satisfied]：主线 drm/msm 在 SM8750 Video Mode 下未启用 CESTA HW sleep，与 Android dtbo_a 约束自然一致。 */
            attribute currentStatus : String = "Satisfied";
            attribute cestaHwSleepDisabled : Boolean = true;
            require constraint { cestaHwSleepDisabled == true }
        }

        requirement def SR_DRV_04_OplusPanelFeatureSysfsBridge {
            doc /* SR-DRV-04 [Gap]：无 oplus_display sysfs 桥接，背光走标准 Linux backlight 子系统，CABC/动态 OSC 时钟未暴露。 */
            attribute currentStatus : String = "Gap";
        }
    }

    package SR_POWER_Baseline {
        requirement def SR_POWER_01_ScaledIccBwByRefreshRate {
            doc /* SR-POWER-01 [Gap]：P0-a 实测 Family A (120/60/30 Hz) 均锁 5,977,055 kBps，Family B (90/50/48 Hz) 为 4,182,589 kBps (-30.02%)，全 6 档 DDR 仍钉在 1708 MHz (68.6%-98.8%)。 */
            attribute currentStatus : String = "Gap (P0-b target)";
            attribute familyAAvgBwKbps : Integer = 5977055;
            attribute familyBAvgBwKbps : Integer = 4182589;
            attribute measuredPeakBwKbps : Integer = 800000;
            attribute measuredActiveDdrFloorMHz : Integer = 1708;
            require constraint { familyAAvgBwKbps == 5977055 and familyBAvgBwKbps == 4182589 and measuredActiveDdrFloorMHz == 1708 }
        }

        requirement def SR_POWER_02_BlankZeroBwAndGdscCollapse {
            doc /* SR-POWER-02 [Satisfied]：DPMS 熄屏与挂起后 dpu_core_perf_crtc_release_bw 正确释放带宽并关闭 MDSS 电源域。 */
            attribute currentStatus : String = "Satisfied";
            attribute blankDisplayBwKbps : Integer = 0;
            require constraint { blankDisplayBwKbps == 0 }
        }

        requirement def SR_POWER_03_SuspendDdrLpmResidency {
            doc /* SR-POWER-03 [Satisfied]：s2idle 休眠实测 cxsd 与 DDR LPM 0xd4 驻留率 99.97%（6h36m 仅耗电 2%）。 */
            attribute currentStatus : String = "Satisfied";
            attribute measuredLpmResidencyPct : Real = 99.97;
            require constraint { measuredLpmResidencyPct >= 99.0 }
        }
    }

    /* ==================== Spec42 Views ==================== */

    view requirementsOverview : GeneralView {
        doc /* Linux 主线显示电源需求对齐与 P0-a 实测状态总览图 */
        expose LinuxDisplayPowerRequirements::**;
    }
}
