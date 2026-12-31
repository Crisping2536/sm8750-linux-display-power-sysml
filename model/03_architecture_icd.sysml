package LinuxDisplayPowerArchitecture {
    doc /*
     * 03_architecture_icd.sysml
     * =========================================================================
     * OnePlus Pad 2 Pro (OPD2413 / SM8750) 日常生产内核 (erhai-daily-20261231)
     * 与 KWin 6.6.7+erhai6 显示功耗系统 4 层逻辑架构、接口控制定义 (ICD) 与 14 项需求分配。
     * 严格保留与 Android SDE 模型 (DisplayPowerArchitectureAndICD) 的 1:1 端口、连线与分配槽位对齐。
     */

    private import ScalarValues::*;
    private import StandardViewDefinitions::*;
    private import LinuxDisplayPowerRequirements::SR_PANEL_Baseline::*;
    private import LinuxDisplayPowerRequirements::SR_POLICY_Baseline::*;
    private import LinuxDisplayPowerRequirements::SR_DRV_Baseline::*;
    private import LinuxDisplayPowerRequirements::SR_POWER_Baseline::*;

    // =========================================================================
    // 1. 跨层流转项 (Item Definitions — 与 Android 模型 1:1 对齐)
    // =========================================================================
    item def AtomicFrameCommit {
        doc /* DRM Atomic 帧提交：含 Primary 图层 (mutable zpos=127)、双 ViG NV12 零拷贝覆盖/底层 (plane[70], zpos=0, BT.601/709 Limited/Full) 及可选无 ALLOW_MODESET 的 Seamless MODE_ID。 */
    }

    item def RefreshRateAndPowerDirective {
        doc /* 刷新率、CABC 与功耗指令：含 KWin DrmSeamlessDrrController 模式选择、org.kde.KWin.SeamlessModeTest.drrStateChanged 信号、UPower PowerProfiles 与 DPMS 状态。 */
    }

    item def DsiVideoDscStream {
        doc /* 双 DSI 4-lane Video Mode + DSC 1.2 (3:1, 8 bpp) 高速像素流，单 PLL 恒定 bitclk=1,362,553,947 Hz，经双缓冲 H/V Porch 寄存器在 VSYNC 边界无黑屏切换。 */
    }

    item def DcsLpControlCmd {
        doc /* 主 DSI 链路 LP 模式 MIPI DCS 控制指令：面板初始化/亮灭屏及 XN242 CABC 模式切换 (0xff 0x10; 0xfb 0x01; 0x55 0x00..0x03)。 */
    }

    item def BacklightBrightnessCmd {
        doc /* I2C 背光亮度指令 (0..2047) 经 PowerDevil / ALS 写入双 KTZ8868，硬件内部与面板 CABC PWM 信号相乘 (BL_CFG1=0xB3)。 */
    }

    item def DpuClockVote {
        doc /* DPU 核心时钟投票：2-LM mode_clk 减半 + 1.05x 冗余系数，映射 7 档 DISPCC OPP (156/207/337/417/532/575/660 MHz TURBO)，息屏经 clk_branch2_ops 归零。 */
    }

    item def IccBandwidthVote {
        doc /* RPMh Interconnect 带宽投票：DPU qnm_mdp 分离帧均 AB (1.20x) 与每管线 IB (floor 800,000 kBps)，叠加 Iris VPU 3.5 video-mem 动态 FPS 投票。 */
    }

    item def GdscPowerRequest {
        doc /* 电源域开关请求：MDSS GDSC 亮灭屏塌陷与 arm-smmu runtime suspend clk_bulk_disable_unprepare() 释放 gpucc/MX/CX 电源轨。 */
    }

    item def DdrOppControlSignal {
        doc /* RPMh BCM 汇总生成的 LPDDR5X 频点控制信号 (200/547/1353/1708 MHz 活动态及 s2idle 0xd4 LPM)。 */
    }

    // =========================================================================
    // 2. 跨层接口端口定义 (Port Definitions — 与 Android 模型 1:1 对齐)
    // =========================================================================
    port def UserspaceToDriverPort {
        out item frameCommit : AtomicFrameCommit;
        out item policyDirective : RefreshRateAndPowerDirective;
    }

    port def DsiLinkPort {
        out item videoStream : DsiVideoDscStream;
        out item dcsCmd : DcsLpControlCmd;
    }

    port def BacklightControlPort {
        out item blCmd : BacklightBrightnessCmd;
    }

    port def PowerVotePort {
        out item clkVote : DpuClockVote;
        out item bwVote : IccBandwidthVote;
        out item gdscReq : GdscPowerRequest;
    }

    port def RpmhToDdrPort {
        out item ddrOpp : DdrOppControlSignal;
    }

    // =========================================================================
    // 3. Layer 2: 用户态策略与合成层 (Userspace Policy Layer)
    // =========================================================================
    part def KwinWaylandCompositor {
        doc /*
         * KWin 6.6.7 (4:6.6.7-0ubuntu0.1+erhai6, quilt 0003-0009)：
         * 1) 0003-0006：硬件 Limited YUV + SDR BT.1886 覆盖层、Primary 可变 zpos=127 窗口底层、
         *    PreferEfficiency 分数缩放偶对齐、全屏 UI Z-order 防反转保护；
         * 2) 0007：DrmOutput::setSeamlessMode() 无 ALLOW_MODESET 原子提交；
         * 3) 0009：D-Bus /SeamlessModeTest (org.kde.KWin.SeamlessModeTest.drrStateChanged) 去重状态广播。
         */
        attribute packageVersion : String = "4:6.6.7-0ubuntu0.1+erhai6";
        attribute overlayEnvEnabled : Boolean = true;
        attribute zeroCopyYuvOverlay : Boolean = true;
        attribute primaryMutableZpos : Integer = 127;
        attribute seamlessModeSwitchEnabled : Boolean = true;
    }

    part def KwinSeamlessDrrAndCabcPolicy {
        doc /*
         * KWin 原生 Seamless DRR 调度器 (0008, DrmSeamlessDrrController) 与 erhai-cabc-drr.service (架构 B1+)：
         * - 取代已停用的独立 erhai-auto-dfps.service；
         * - 10 个 Reason 状态 (DISABLED/UNAVAILABLE/VRR_YIELD/PROFILE_LOCK/INPUT_MAX/PROBE_BOOST/TYPING/VIDEO_MATCH/HOLD/IDLE)；
         * - 精准定时：INPUT_MAX 1300 ms、TYPING 1000 ms (>=59 Hz)、PROBE_BOOST 2500 ms、IDLE 1800 ms、降档冷却 2000 ms、静态 IDLE 停表零唤醒；
         * - erhai-cabc-drr 监听 drrStateChanged (DSI-1)，按 1200 ms 确认 / 5000 ms 保持驱动 XN242 CABC (ui / video / off)。
         */
        attribute autoDfpsEnabled : Boolean = true;
        attribute nativeKwinDrr : Boolean = true;
        attribute inputMaxHoldMs : Integer = 1300;
        attribute typingHoldMs : Integer = 1000;
        attribute idleGraceMs : Integer = 1800;
        attribute cabcDaemonUnit : String = "erhai-cabc-drr.service";
        attribute cabcVideoConfirmMs : Integer = 1200;
        attribute cabcVideoHoldMs : Integer = 5000;
    }

    part def ErhaiKdedAndPowerGuard {
        doc /*
         * erhai-kded.service (Rust, PowerGate 监控 ScreenSaver/login1/UPower/DRM dpms + ALS setBrightnessSilent)
         * 与 tablet-lid-charge-guard.service (Rust, 3 态电源键、15 s 锁屏息屏、3 min 电池 s2idle、200 ms 霍尔翻盖)。
         */
        attribute alsDebounceMs : Integer = 300;
        attribute lockScreenBlankSec : Integer = 15;
        attribute batterySuspendDelaySec : Integer = 180;
    }

    part def ErhaiThermalAndInputBoostPolicy {
        doc /*
         * erhai-thermal.service (机身 NTC 闭环温控) + tuned-ppd (UPower.PowerProfiles 联动 KWin PROFILE_LOCK 与 CABC 旁路)
         * + erhai-input-boost.service (P1-a, 384/1017 MHz 空闲底频，205-305 us 事件触发)。
         * 仍待补齐：erhai-thermal 到 KWin DRR 刷新率上限的直连通道 (SR_POLICY_02)。
         */
        attribute inputBoostIdleFloorActive : Boolean = true;
        attribute thermalToFpsCapLinked : Boolean = false;
    }

    part def UserspacePolicyLayer {
        port toDriver : UserspaceToDriverPort;

        part compositor : KwinWaylandCompositor;
        part rateDirector : KwinSeamlessDrrAndCabcPolicy;
        part kdedPowerGuard : ErhaiKdedAndPowerGuard;
        part thermalPower : ErhaiThermalAndInputBoostPolicy;
    }

    // =========================================================================
    // 4. Layer 3: 内核显示驱动层 (Kernel Display Driver Layer)
    // =========================================================================
    part def DpuEncoderAndSeamlessBridge {
        doc /*
         * DPU CRTC/Encoder (dpu_crtc_check_seamless_mode_switch, dpu_encoder_phys_vid_seamless_mode_update)
         * 与 mainline 风格 drm_bridge/drm_panel 无缝协商链 (1f684362ba8c / e03cabde9c94)：
         * 在 atomic_check 清除 mode_changed 绕过全量 modeset，kickoff 时通过 hw_intf->ops.update_timing()
         * 与 programmable_fetch_config() 双缓冲写入新 H/V Porch，并在 commit_done 解除双缓冲锁定。
         */
        attribute dfpsMechanism : String = "Mainline drm_bridge/panel + DPU/DSI double-buffered H/V Porch fastset";
        attribute bypassesAllowModeset : Boolean = true;
    }

    part def DpuCorePerfAndVigPipeline {
        doc /*
         * DPU12 核心性能与 ViG 覆盖管线 (erhai-daily-20261231)：
         * - 性能/带宽 (d3bacf09a575 / 7e52b6996f1b / d5374eb4a7f5 / e78b5ea6c9ef / 4bdbe20e18ec / 2f0e503e3bdb)：
         *   atomic_check 按需计算、32-bit 溢出修复、AB (1.20x) 与每管线 IB (floor 800 MB/s) 分离、
         *   2-LM mode_clk 减半 (540.96 / 378.5 MHz)、7 档 OPP 至 660 MHz TURBO、disp_cc_mdss_mdp_clk clk_branch2_ops 门控；
         * - ViG 零拷贝 (6f34bd08fdda / 1b21166c5690 / aefd4f44390a / 22d4d980c441)：
         *   COLOR_ENCODING/RANGE (BT.601/709, Limited/Full)、QSEED4 v3.4 (H=7/V=3 预载与连续相位)、
         *   SSPP_SW_PIX_EXT_C3_TB 修复与虚拟平面不可见 SSPP 清理。
         */
        attribute topology : String = "2-LM / 2-DSC / 2-INTF";
        attribute maxMdpOppMHz : Integer = 660;
        attribute clkInefficiencyFactor : Integer = 105;
        attribute bwInefficiencyFactor : Integer = 120;
        attribute minDramIbKbps : Integer = 800000;
        attribute qseed4PreloadH : Integer = 7;
        attribute qseed4PreloadV : Integer = 3;
    }

    part def DualDsiHostAndPhy {
        doc /*
         * 双 DSI 6G (>=v2.2.1) 主从绑定宿主与 PHY (9756501d5245)：
         * 恒定单 PLL bitclk=1,362,553,947 Hz (pclk_tol=1000 Hz)，无缝切换时按主->从顺序写
         * REG_DSI_TIMING_DB_MODE (0x1e8) -> 6 组时序寄存器 -> REG_DSI_TIMING_FLUSH (0x1e4)，
         * 失败时 70 ms 超时回滚恢复 prev_mode。
         */
        attribute dsi6gDoubleBuffer : Boolean = true;
        attribute timingDbModeOffset : String = "0x1e8";
        attribute timingFlushOffset : String = "0x1e4";
        attribute pclkTolHz : Integer = 1000;
    }

    part def PanelNt36536Driver {
        doc /*
         * drivers/gpu/drm/panel/panel-novatek-nt36536.c (7706b66af52e / fa6836044bab / e0b65e9f8d19)：
         * 暴露 csot,xn242 6 档单 PLL 时序 (120/60/30 + 90/50/48 Hz, 120 Hz 首选)、
         * csot_xn242_can_seamless_mode_switch() 与 cabc_mode / cabc_available_modes sysfs 接口。
         */
        attribute exposedModeCount : Integer = 6;
        attribute preferredModeHz : Integer = 120;
        attribute hasCabcSysfs : Boolean = true;
    }

    part def KernelDisplayDriverLayer {
        port fromUserspace : ~UserspaceToDriverPort;
        port toPanel : DsiLinkPort;
        port toBacklight : BacklightControlPort;
        port toPower : PowerVotePort;

        part encoderVid : DpuEncoderAndSeamlessBridge;
        part corePerfDpu : DpuCorePerfAndVigPipeline;
        part dualDsiPhy : DualDsiHostAndPhy;
        part panelDrv : PanelNt36536Driver;
    }

    // =========================================================================
    // 5. Layer 1: 面板与背光硬件层 (Panel Hardware Layer)
    // =========================================================================
    part def Xn242VideoModeDdic {
        doc /* CSOT XN242 (NT36536) 3392x2400 13.2" LCD DDIC：支持恒定 bitclk H/V Porch 无缝切换与 4 档硬件 CABC (0x55) PWM 调制输出。 */
        attribute resolution : String = "3392x2400";
        attribute dscRatio : String = "3:1 (8 bpp)";
        attribute hardwareCabcModes : String = "off | ui | still | video";
    }

    part def Ktz8868BacklightIc {
        doc /* 双 KTZ8868 I2C 背光驱动 IC (BL_CFG1=0xB3 I2C x PWM 混合调光)：cabc=video 下 PWM2DIG 由 2047 降至 ~1897-1900 实现背光节能。 */
        attribute blMaxLevel : Integer = 2047;
        attribute cabcVideoPwm2DigTyp : Integer = 1897;
    }

    part def PanelHardwareLayer {
        port fromDsi : ~DsiLinkPort;
        port fromBlCtrl : ~BacklightControlPort;

        part ddic : Xn242VideoModeDdic;
        part backlightIc : Ktz8868BacklightIc;
    }

    // =========================================================================
    // 6. Layer 4: SoC 功耗、时钟与互联层 (SoC Power & Interconnect Layer)
    // =========================================================================
    part def IccAndRpmhVoter {
        doc /*
         * RPMh Interconnect 聚合投票器：
         * - qnm_mdp：按实际帧率投出 AB (1.21-4.84 GB/s) 与每管线 IB；
         * - qnm_video_mvp / video-mem (Iris VPU 3.5)：10cb21b3b86d/6b17a38d8c6b 动态 FPS 投票 + 3df9589c3b1e 固件启动后立即释放 15 GB/s 引导投票至 1 MB/s。
         */
        attribute qnmMdpIdle30HzAvgBwGBps : Real = 1.21;
        attribute irisBootBwRestored : Boolean = true;
    }

    part def MdssGdscAndSmmuDomain {
        doc /*
         * MDSS GDSC、DISPCC 与 SMMU 电源域：
         * - disp_cc_mdss_mdp_clk (0x8010) 切为 clk_branch2_ops，息屏 enable_count=0 允许 mdss_gdsc 彻底塌陷；
         * - iommu/arm-smmu (d1e1548e7fee) runtime suspend 执行 clk_bulk_disable_unprepare()，释放 gpucc 使 MX/CX 轨进入 off-0 (0)。
         */
        attribute mdpClkOps : String = "clk_branch2_ops";
        attribute armSmmuUnprepareOnSuspend : Boolean = true;
    }

    part def Lpddr5xController {
        doc /* LPDDR5X 内存控制器：亮屏随 AB/IB 缩放至 200/547/1353/1708 MHz，息屏及 s2idle 下 DDR LPM 0xd4 驻留率 99.97% (Wi-Fi 活跃时 WCN7850 PCIe 可维持 1708 MHz 底频)。 */
        attribute s2idleLpmResidencyPct : Real = 99.97;
        attribute knownWifiPcieFloorMHz : Integer = 1708;
    }

    part def SocPowerInterconnectLayer {
        port fromDriver : ~PowerVotePort;

        part iccRpmh : IccAndRpmhVoter {
            port toDdr : RpmhToDdrPort;
        }
        part mdssGdsc : MdssGdscAndSmmuDomain;
        part ddrCtrl : Lpddr5xController {
            port fromRpmh : ~RpmhToDdrPort;
        }
    }

    // =========================================================================
    // 7. 顶层装配体、跨层连线 (5 条) 与 14 项需求分配 (与 Android 模型 1:1 对齐)
    // =========================================================================
    part linuxDisplayPowerArchitecture {
        part userspacePolicy : UserspacePolicyLayer;
        part kernelDriver : KernelDisplayDriverLayer;
        part panelHw : PanelHardwareLayer;
        part socPower : SocPowerInterconnectLayer;

        connect userspacePolicy.toDriver to kernelDriver.fromUserspace;
        connect kernelDriver.toPanel to panelHw.fromDsi;
        connect kernelDriver.toBacklight to panelHw.fromBlCtrl;
        connect kernelDriver.toPower to socPower.fromDriver;
        connect socPower.iccRpmh.toDdr to socPower.ddrCtrl.fromRpmh;

        satisfy requirement srPanel01 : SR_PANEL_01_DualDsiVideoModeDsc by panelHw.ddic;
        satisfy requirement srPanel02 : SR_PANEL_02_ConstantBitclkHvPorchDfps by panelHw.ddic;
        satisfy requirement srPanel03 : SR_PANEL_03_ExternalKtz8868Backlight by panelHw.backlightIc;
        satisfy requirement srPanel04 : SR_PANEL_04_CabcContentAdaptiveBacklight by panelHw.ddic;

        satisfy requirement srPolicy01 : SR_POLICY_01_ContentAndTouchRateArbitration by userspacePolicy.rateDirector;
        satisfy requirement srPolicy02 : SR_POLICY_02_ThermalLevelToFpsCap by userspacePolicy.thermalPower;
        satisfy requirement srPolicy03 : SR_POLICY_03_ZeroCopyOverlayRouting by userspacePolicy.compositor;

        satisfy requirement srDrv01 : SR_DRV_01_ImmediateHvPorchUpdate by kernelDriver.encoderVid;
        satisfy requirement srDrv02 : SR_DRV_02_DynamicCorePerfBwAndClk by kernelDriver.corePerfDpu;
        satisfy requirement srDrv03 : SR_DRV_03_CestaHwSleepDisabledGuard by kernelDriver.dualDsiPhy;
        satisfy requirement srDrv04 : SR_DRV_04_OplusPanelFeatureSysfsBridge by kernelDriver.panelDrv;

        satisfy requirement srPower01 : SR_POWER_01_ScaledIccBwByRefreshRate by socPower.iccRpmh;
        satisfy requirement srPower02 : SR_POWER_02_BlankZeroBwAndGdscCollapse by socPower.mdssGdsc;
        satisfy requirement srPower03 : SR_POWER_03_SuspendDdrLpmResidency by socPower.ddrCtrl;
    }

    // =========================================================================
    // 8. Spec42 视图 (GeneralView / InterconnectionView / GridView)
    // =========================================================================
    view architectureStructure : GeneralView {
        doc /* 架构结构视图：4 层组件分解 (erhai-daily-20261231 + KWin 6.6.7+erhai6)。 */
        expose linuxDisplayPowerArchitecture::**;
    }

    view architectureInterconnection : InterconnectionView {
        doc /* 接口互联视图：5 条跨层数据流、控制流、背光流与功耗投票连线。 */
        expose linuxDisplayPowerArchitecture::**;
    }

    view allocationMatrix : GridView {
        doc /* 需求分配矩阵：14 项分层系统需求到日常内核与用户态部件的映射。 */
        expose linuxDisplayPowerArchitecture::**;
    }
}
