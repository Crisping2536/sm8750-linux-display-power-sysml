package LinuxDisplayPowerRequirements {
    doc /*
     * Module 2: Requirements & Measured Current Baseline (MOP / TPM) — Ubuntu Mainline Linux.
     *
     * 与 Android 模型 (sm8750-display-power-sysml::DisplayPowerRequirements) 使用完全一致的
     * 顶层需求（R1–R5）与四层子系统需求编号（SR_PANEL_01..04, SR_POLICY_01..03, SR_DRV_01..04, SR_POWER_01..03），
     * 并用 currentStatus ("Satisfied" / "Partial" / "Gap") 精确标明当前 7.4.0-rc2-erhai-dev 实测达成度。
     */

    private import ScalarValues::*;
    private import StandardViewDefinitions::*;

    /* ==================== 1. Top-Level System Requirements (与 Android R1–R5 对齐) ==================== */

    requirement def R1_SeamlessMultiRateVideoDfps {
        doc /* R1 [Gap]：目标 7 档（144/120/90/60/50/48/30 Hz）无黑屏 Porch DFPS；当前 Linux 仅支持 120/90 Hz 固定模式且 Vrr: incapable。 */
        attribute currentStatus : String = "Gap";
    }

    requirement def R2_DynamicDpuBandwidthAndClockScaling {
        doc /* R2 [Partial]：drm/msm 具备 dpu_core_perf_crtc_update，但因固定 120 Hz 扫屏，qnm_mdp 持续投票 5.98 GB/s 导致 DDR 死锁 1708 MHz。 */
        attribute currentStatus : String = "Partial";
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

    /* ==================== 2. Subsystem Requirements (Measured Linux Baseline) ==================== */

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
            doc /* SR-PANEL-02 [Gap]：当前 panel 驱动仅注册 120 Hz 与 90 Hz 两档模式，缺失 60/50/48/30/144 Hz 时序及无闪烁 VFP 切换。 */
            attribute currentStatus : String = "Gap";
            attribute currentModeCount : Integer = 2;
            attribute targetModeCount : Integer = 7;
            attribute minCurrentHz : Integer = 90;
            attribute maxCurrentHz : Integer = 120;
            require constraint { currentModeCount < targetModeCount }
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
            doc /* SR-POLICY-01 [Gap]：KWin Wayland 当前无触控空闲降刷与视频帧率自动匹配策略，恒定 120 Hz（需人工切 90 Hz）。 */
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
            doc /* SR-DRV-01 [Gap]：主线 dpu_encoder_phys_vid 尚不支持类似 SDE dfps_immediate_porch_mode_both_hv_porch 的无 modeset VFP 原子更新。 */
            attribute currentStatus : String = "Gap";
        }

        requirement def SR_DRV_02_DynamicCorePerfBwAndClk {
            doc /* SR-DRV-02 [Partial]：dpu_core_perf_crtc_update 已工作（120 Hz 时 mdp_clk = 575 MHz），但缺少 UIDLE 与 LLCC 动态配额更新。 */
            attribute currentStatus : String = "Partial";
            attribute measuredMdpClkHz : Integer = 575000000;
            attribute uidleSupported : Boolean = false;
            attribute llccPerfUpdateSupported : Boolean = false;
            require constraint { measuredMdpClkHz == 575000000 }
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
            doc /* SR-POWER-01 [Gap]：亮屏固定 120 Hz 导致 qnm_mdp 恒定投票 5977055 kB/s，DDR 100% 托底 >= 1708 MHz（547/1353/1555 MHz 全为 0 ticks）。 */
            attribute currentStatus : String = "Gap";
            attribute measuredMdpBwKbps : Integer = 5977055;
            attribute measuredActiveDdrFloorMHz : Integer = 1708;
            require constraint { measuredMdpBwKbps == 5977055 and measuredActiveDdrFloorMHz == 1708 }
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
        doc /* Linux 主线显示电源需求对齐与当前实测状态总览图 */
        expose LinuxDisplayPowerRequirements::**;
    }
}
