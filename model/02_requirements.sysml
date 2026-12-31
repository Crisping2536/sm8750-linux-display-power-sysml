package LinuxDisplayPowerRequirements {
    doc /*
     * 02_requirements.sysml
     * =========================================================================
     * 与 Android SDE 模型 (DisplayPowerRequirements) 1:1 对齐的 5 项顶层需求 (R1-R5)
     * 及 14 项分层系统需求 (SR_PANEL / SR_POLICY / SR_DRV / SR_POWER)，
     * 全部基于日常生产内核 erhai-daily-20261231 (3df9589c3b1e) 与 KWin 6.6.7+erhai6 实证更新。
     */

    private import ScalarValues::*;
    private import StandardViewDefinitions::*;

    // =========================================================================
    // 1. 顶层需求 (Top-Level Requirements R1 - R5 — 与 Android 模型 1:1 对齐)
    // =========================================================================
    requirement def R1_SeamlessMultiRateVideoDfps {
        doc /* [Satisfied (6/7 modes)] 在不中断 DSI Video 流且无需 ALLOW_MODESET 全量模式重置的前提下，跨 Porch 族无缝切换 120/90/60/50/48/30 Hz (144 Hz 当前刻意省略)。 */
        attribute currentStatus : String = "Satisfied (6/7 modes: 120/90/60/50/48/30 Hz cross-family seamless; 144 Hz omitted)";
    }

    requirement def R2_DynamicDpuBandwidthAndClockScaling {
        doc /* [Satisfied] DPU 在 atomic_check 按需计算带宽与时钟，分离帧均 AB (1.20x) 与每管线 IB (floor 800 MB/s)，2-LM mode_clk 减半并补齐 660 MHz TURBO OPP；Iris VPU 固件启动后立即释放 15 GB/s 引导投票。 */
        attribute currentStatus : String = "Satisfied (AB/IB split + 2-LM halving + 660 MHz TURBO + Iris BW restore)";
    }

    requirement def R3_ZeroCopyVideoOverlayPath {
        doc /* [Satisfied] 视频解码输出 NV12 DMA-BUF 经 KWin 6.6.7+erhai6 直通 DPU plane[70] 双 ViG 硬件覆盖层与窗口底层 (zpos=0 < primary 127)，配合 COLOR_ENCODING/RANGE 与 QSEED4 v3.4 消除 GPU 色彩转换。 */
        attribute currentStatus : String = "Satisfied (plane[70] dual-ViG NV12 fullscreen & windowed underlay + QSEED4 v3.4)";
    }

    requirement def R4_ClosedLoopThermalAndBacklightControl {
        doc /* [Partial] XN242 CABC (off/ui/still/video) 已通过 erhai-cabc-drr 与 KWin drrStateChanged 闭环，ALS 自动亮度与 erhai-thermal 机身温控已上线，但机身温度到刷新率上限的联动 (SR_POLICY_02) 仍待补齐。 */
        attribute currentStatus : String = "Partial (CABC + ALS + skin thermal active; thermal->FPS cap unlinked)";
    }

    requirement def R5_CleanBlankAndSuspendPowerCollapse {
        doc /* [Satisfied] 息屏后 DPU ICC 带宽归零、disp_cc_mdss_mdp_clk (clk_branch2_ops) 关断、mdss_gdsc 塌陷，arm-smmu unprepare 释放 gpucc/MX/CX 轨，s2idle DDR LPM 0xd4 驻留率达 99.97%。 */
        attribute currentStatus : String = "Satisfied (disp_cc_mdss_mdp_clk gating + arm-smmu MX/CX collapse + 99.97% s2idle LPM)";
    }

    // =========================================================================
    // 2. 分层系统需求 (SR_PANEL / SR_POLICY / SR_DRV / SR_POWER)
    // =========================================================================
    package SR_PANEL_Baseline {
        doc /* Layer 1 面板与背光硬件需求基线 (CSOT XN242 + 双 KTZ8868)。 */

        requirement def SR_PANEL_01_DualDsiVideoModeDsc {
            doc /* [Satisfied] 驱动 3392x2400 双 DSI 4-lane Video Mode + DSC 1.2 (3:1, 8 bpp, 每链路压缩 HACT=566)，单 PLL 校准 bitclk=1,362,553,947 Hz。 */
            attribute currentStatus : String = "Satisfied";
            attribute hActive : Integer = 3392;
            attribute vActive : Integer = 2400;
            attribute dsiLinkCount : Integer = 2;
            attribute dscBpp : Integer = 8;
            attribute linkHactDsc : Integer = 566;
            attribute calibratedBitclkHz : Integer = 1362553947;
            require constraint { dsiLinkCount == 2 and dscBpp == 8 }
        }

        requirement def SR_PANEL_02_ConstantBitclkHvPorchDfps {
            doc /* [Satisfied (6/7 modes)] 面板驱动暴露 6 档恒定单 PLL bitclk 模式：Family A (120/60/30 Hz, H=50/32/64) 与 Family B (90/50/48 Hz, H=210/80/160)，跨族压缩 pclk 差仅 88 Hz (<1000 Hz 容差)；144 Hz 暂未纳入。 */
            attribute currentStatus : String = "Satisfied (6/7 modes; 144 Hz omitted)";
            attribute dailyModeCount : Integer = 6;
            attribute targetModeCount : Integer = 7;
            attribute crossFamilyPclkDeltaHz : Integer = 88;
            attribute pclkTolHz : Integer = 1000;
            attribute singlePllLocked : Boolean = true;
            require constraint { dailyModeCount >= 6 and crossFamilyPclkDeltaHz <= pclkTolHz }
        }

        requirement def SR_PANEL_03_ExternalKtz8868Backlight {
            doc /* [Satisfied] 双 KTZ8868 I2C 背光驱动工作于 I2C x PWM 混合模式 (BL_CFG1=0xB3, PWM_ENABLE=1)，满量程 2047，与 DDIC CABC PWM 输出自动硬件相乘。 */
            attribute currentStatus : String = "Satisfied";
            attribute blMaxLevel : Integer = 2047;
            attribute pwmMultiplyEnabled : Boolean = true;
            require constraint { blMaxLevel == 2047 and pwmMultiplyEnabled }
        }

        requirement def SR_PANEL_04_CabcContentAdaptiveBacklight {
            doc /* [Satisfied] panel-novatek-nt36536 (e0b65e9f8d19) 针对 csot,xn242 暴露 cabc_mode / cabc_available_modes sysfs (off/ui/still/video)，通过主 DSI 链路下发 LP DCS (0xff 0x10; 0xfb 0x01; 0x55 0x00..0x03)。 */
            attribute currentStatus : String = "Satisfied";
            attribute exposedCabcModes : Integer = 4;
            attribute sysfsNodePath : String = "/sys/bus/mipi-dsi/devices/ae94000.dsi.0/cabc_mode";
            require constraint { exposedCabcModes == 4 }
        }
    }

    package SR_POLICY_Baseline {
        doc /* Layer 2 用户态策略需求基线 (KWin 6.6.7+erhai6 + erhai-cabc-drr + erhai-thermal + erhai-input-boost)。 */

        requirement def SR_POLICY_01_ContentAndTouchRateArbitration {
            doc /* [Satisfied] KWin 6.6.7+erhai6 原生 DrmSeamlessDrrController 接管全局刷新率仲裁 (取代独立 erhai-auto-dfps)，支持 10 个 Reason 状态、输入瞬态拉满 (1300 ms)、打字保底 (>=59 Hz)、视频节奏匹配 (48/50/60/30 Hz)、30 Hz 零唤醒空闲与 VRR/Performance 退让。 */
            attribute currentStatus : String = "Satisfied";
            attribute minSeamlessHz : Integer = 30;
            attribute maxSeamlessHz : Integer = 120;
            attribute drrReasonCount : Integer = 10;
            attribute nativeKwinDrrEnabled : Boolean = true;
            attribute idleTimerStoppedWhenSettled : Boolean = true;
            require constraint { nativeKwinDrrEnabled and minSeamlessHz == 30 and maxSeamlessHz == 120 }
        }

        requirement def SR_POLICY_02_ThermalLevelToFpsCap {
            doc /* [Gap] erhai-thermal.service 已实现机身 NTC 闭环温控，但尚未与 KWin DRR 刷新率上限建立联动接口。 */
            attribute currentStatus : String = "Gap";
            attribute thermalFpsLinkEnabled : Boolean = false;
        }

        requirement def SR_POLICY_03_ZeroCopyOverlayRouting {
            doc /* [Satisfied] KWin 6.6.7+erhai6 (0003-0006) + Firefox (fix/dmabuf-yuv-plane-modifiers) + qualcomm-iris-vaapi (pool=32) 实现全屏与窗口底层 (primary zpos=127, underlay plane[70] zpos=0) 100% NV12 硬件零拷贝，含分数缩放偶对齐与全屏 UI Z-order 防反转保护。 */
            attribute currentStatus : String = "Satisfied";
            attribute kwinOverlaysEnabled : Boolean = true;
            attribute firefoxDirectYuvOverlay : Boolean = true;
            attribute windowedUnderlayPrimaryZpos : Integer = 127;
            attribute zOrderInversionGuard : Boolean = true;
            require constraint { kwinOverlaysEnabled and firefoxDirectYuvOverlay and windowedUnderlayPrimaryZpos == 127 }
        }
    }

    package SR_DRV_Baseline {
        doc /* Layer 3 内核显示驱动需求基线 (drm/msm DPU1 + DSI 6G + drm_bridge/panel + DISPCC)。 */

        requirement def SR_DRV_01_ImmediateHvPorchUpdate {
            doc /* [Satisfied] 通过 mainline 风格 4 补丁链 (1f684362ba8c / 9756501d5245 / e03cabde9c94 / fa6836044bab) 实现无 ALLOW_MODESET 的双缓冲 H/V Porch 无缝更新 (DSI TIMING_DB_MODE + 6 时序寄存器 + TIMING_FLUSH 与 DPU hw_intf->ops.update_timing())，含 70 ms 回滚保护。 */
            attribute currentStatus : String = "Satisfied";
            attribute bypassesFullModeset : Boolean = true;
            attribute doubleBufferedDsiTiming : Boolean = true;
            attribute rollbackTimeoutMs : Integer = 70;
            require constraint { bypassesFullModeset and doubleBufferedDsiTiming }
        }

        requirement def SR_DRV_02_DynamicCorePerfBwAndClk {
            doc /* [Satisfied (2-LM; UIDLE/LLCC & 1-commit aggregate lag open)] DPU 按需在 atomic_check 计算带宽与时钟、修复 32-bit 溢出、分离 AB (1.20x) 与每管线 IB、2-LM mode_clk 减半、补齐 660 MHz TURBO OPP (解锁 4K60 612.4 MHz 分裂 ViG) 并启用 disp_cc_mdss_mdp_clk clk_branch2_ops 门控。 */
            attribute currentStatus : String = "Satisfied (2-LM; 1-commit aggregate lag & UIDLE/LLCC open)";
            attribute displayTopology : String = "2-LM / 2-DSC / 2-INTF";
            attribute mdpMaxOppMHz : Integer = 660;
            attribute twoLmModeClkHalved : Boolean = true;
            attribute abIbSeparated : Boolean = true;
            attribute vtotalFpsAvgBwDefect : Boolean = false;
            attribute mdpClkGatingEnabled : Boolean = true;
            attribute uidleSupported : Boolean = false;
            attribute llccPerfUpdateSupported : Boolean = false;
            require constraint { mdpMaxOppMHz == 660 and twoLmModeClkHalved and abIbSeparated and not vtotalFpsAvgBwDefect }
        }

        requirement def SR_DRV_03_CestaHwSleepDisabledGuard {
            doc /* [Satisfied] 维持 Video Mode 下不启用命令模式 CESTA/idle_pc 硬件睡眠，防止面板失步与花屏。 */
            attribute currentStatus : String = "Satisfied";
            attribute cestaHwSleepDisabled : Boolean = true;
            require constraint { cestaHwSleepDisabled }
        }

        requirement def SR_DRV_04_OplusPanelFeatureSysfsBridge {
            doc /* [Partial] 已在 DSI 面板设备节点暴露 XN242 cabc_mode / cabc_available_modes sysfs ABI；厂商私有 oplus_display 聚合桥与标准 DRM CABC connector property 尚未引入。 */
            attribute currentStatus : String = "Partial (XN242 cabc_mode sysfs exposed; no vendor oplus_display bridge)";
            attribute cabcSysfsExposed : Boolean = true;
            attribute drmCabcPropertySupported : Boolean = false;
            require constraint { cabcSysfsExposed }
        }
    }

    package SR_POWER_Baseline {
        doc /* Layer 4 SoC 功耗、ICC 带宽与电源域塌陷需求基线。 */

        requirement def SR_POWER_01_ScaledIccBwByRefreshRate {
            doc /* [Satisfied] qnm_mdp avg_bw 按实际刷新率线性缩放 (静态 30 Hz 1.21 GB/s、23.976p@48 Hz 2.17 GB/s、60p@60 Hz 2.72 GB/s)，min_dram_ib=800,000 kBps；Iris VPU 固件启动后立即释放 15 GB/s 引导投票避免锁死 4224 MHz DDR。 */
            attribute currentStatus : String = "Satisfied";
            attribute idle30HzAvgBwGBps : Real = 1.21;
            attribute video48HzAvgBwGBps : Real = 2.17;
            attribute video60HzAvgBwGBps : Real = 2.72;
            attribute minDramIbKbps : Integer = 800000;
            attribute irisPostBootBwRestore : Boolean = true;
            require constraint { idle30HzAvgBwGBps <= 1.50 and minDramIbKbps == 800000 and irisPostBootBwRestore }
        }

        requirement def SR_POWER_02_BlankZeroBwAndGdscCollapse {
            doc /* [Satisfied] 息屏 DPMS Off 时 DPU 带宽归零、disp_cc_mdss_mdp_clk enable_count=0、mdss_gdsc 塌陷，arm-smmu runtime suspend 通过 clk_bulk_disable_unprepare() 释放 gpucc 使 MX/CX 轨进入 off-0 (0)。 */
            attribute currentStatus : String = "Satisfied";
            attribute blankDisplayBwKbps : Integer = 0;
            attribute mdpClkEnableCountOnBlank : Integer = 0;
            attribute armSmmuUnprepareClks : Boolean = true;
            attribute mxRailOffOnBlank : Boolean = true;
            require constraint { blankDisplayBwKbps == 0 and mdpClkEnableCountOnBlank == 0 and armSmmuUnprepareClks }
        }

        requirement def SR_POWER_03_SuspendDdrLpmResidency {
            doc /* [Satisfied] 电池息屏 3 min 进入 s2idle 后，DDR LPM 0xd4 驻留率保持 99.97% (~0.3%/h 待机耗电)。 */
            attribute currentStatus : String = "Satisfied";
            attribute measuredLpmResidencyPct : Real = 99.97;
            require constraint { measuredLpmResidencyPct >= 99.0 }
        }
    }

    view requirementsOverview : GeneralView {
        doc /* Spec42 需求视图：R1-R5 与 14 项分层系统需求 (erhai-daily-20261231 日常内核实证状态)。 */
        expose LinuxDisplayPowerRequirements::**;
    }
}
