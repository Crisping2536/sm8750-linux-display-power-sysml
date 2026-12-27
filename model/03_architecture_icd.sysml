package LinuxDisplayPowerArchitecture {
    doc /*
     * Module 3: Four-Layer Logical & Physical Architecture, Typed Conjugated Ports (ICD)
     * and Requirement Allocation (satisfy) — Mainline Linux (7.4.0-rc2-erhai-dev drm/msm + KWin Wayland).
     *
     * v0.2.0 同步 P0-a 实机发现：补充 2-LM vs Android 4-LM 拓扑差距、575 MHz NOM_L1 封顶裁剪 144 Hz、
     * 以及 dpu_plane.c vtotal*fps 缺陷导致 30/60/120 Hz 全锁 5,977,055 kBps 的实测属性。
     */

    private import ScalarValues::*;
    private import StandardViewDefinitions::*;
    private import LinuxDisplayPowerRequirements::SR_PANEL_Baseline::*;
    private import LinuxDisplayPowerRequirements::SR_POLICY_Baseline::*;
    private import LinuxDisplayPowerRequirements::SR_DRV_Baseline::*;
    private import LinuxDisplayPowerRequirements::SR_POWER_Baseline::*;

    /* ==================== Interface Items (与 Android 模型完全对齐) ==================== */

    item def AtomicFrameCommit {
        doc /* KWin Wayland 通过 DRM Atomic KMS 提交的合成帧（当前 Firefox 经 WebRender 转为 AR30 UBWC RGB） */
    }

    item def RefreshRateAndPowerDirective {
        doc /* DRM modeset（日常 120/90 Hz；P0-a 实机 6 档 120/90/60/50/48/30 Hz）与 DPMS on/off 指令 */
    }

    item def DsiVideoDscStream {
        doc /* 双路 4-lane MIPI-DSI Video Mode DSC 1.2 压缩像素流（bitclk 1.3626 GHz, byte0 170.32 MHz） */
    }

    item def DcsLpControlCmd {
        doc /* panel-novatek-nt36536 在 DSI LP 模式下发的开关屏 DCS 命令（当前未发 CABC 命令） */
    }

    item def BacklightBrightnessCmd {
        doc /* 经 /sys/class/backlight/backlight 写入 KTZ8868 的亮度值（0–2047） */
    }

    item def DpuClockVote {
        doc /* disp_cc_mdss_mdp_clk（2-LM 全 6 档实测均 575 MHz，上限 575 MHz NOM_L1，对比 Android 4-LM 337 MHz SVS） */
    }

    item def IccBandwidthVote {
        doc /* 向 qnm_mdp@1780000 提交的带宽投票（P0-a 实测 Family A=5,977,055 kBps, Family B=4,182,589 kBps, peak=800,000 kBps） */
    }

    item def GdscPowerRequest {
        doc /* pm_runtime 驱动的 MDSS/DPU GDSC 电源域开关请求 */
    }

    item def DdrOppControlSignal {
        doc /* RPMh 聚合后下发至 LPDDR5X 的频点控制（P0-a 全 6 档亮屏 1708 MHz 占 68.6%-98.8%，s2idle 进入 LPM 0xd4） */
    }

    /* ==================== Typed Ports (与 Android 5 组共轭端口 1:1 对齐) ==================== */

    port def UserspaceToDriverPort {
        doc /* Layer 2 -> Layer 3：DRM Atomic KMS 帧提交、Overlay 平面分配与 modeset/DPMS 接口 */
        out item commit : AtomicFrameCommit;
        out item directive : RefreshRateAndPowerDirective;
    }

    port def DsiLinkPort {
        doc /* Layer 3 -> Layer 1：双路 4-lane DSI Video Mode DSC 像素流与 LP DCS 命令接口 */
        out item videoStream : DsiVideoDscStream;
        out item dcsCmd : DcsLpControlCmd;
    }

    port def BacklightControlPort {
        doc /* Layer 3/2 -> Layer 1：Linux backlight 子系统 -> KTZ8868 IC 接口 */
        out item blCmd : BacklightBrightnessCmd;
    }

    port def PowerVotePort {
        doc /* Layer 3 -> Layer 4：DPU 时钟、ICC 带宽与 GDSC 电源域投票接口 */
        out item clkVote : DpuClockVote;
        out item bwVote : IccBandwidthVote;
        out item gdscReq : GdscPowerRequest;
    }

    port def RpmhToDdrPort {
        doc /* Layer 4 内部：RPMh/ICC 聚合器 -> LPDDR5X 内存控制器接口 */
        out item ddrOpp : DdrOppControlSignal;
    }

    /* ==================== Layer 2: Linux Userspace Policy ==================== */

    part def KwinWaylandCompositor {
        doc /* KDE Plasma 6.6.7 KWin Wayland（KWIN_USE_OVERLAYS=1）：支持 RGB 硬件 Overlay，但 Firefox 多平面 YUV modifier 冲突导致视频需 GPU 转 RGB */
        attribute zeroCopyYuvOverlay : Boolean = false;
        attribute rgbOverlayEnabled : Boolean = true;
        port toDriver : UserspaceToDriverPort;
    }

    part def StaticDisplayModeControl {
        doc /* KScreen / KWin 刷新率控制（对应 Android DisplayModeDirector）：P0-a 暴露 6 档手动切换，Vrr: incapable，无空闲/视频自动降刷 */
        attribute dailyRatesHz : String = "120,90";
        attribute p0aExposedRatesHz : String = "120,90,60,50,48,30";
        attribute autoDfpsEnabled : Boolean = false;
    }

    part def ErhaiKdedAndPowerGuard {
        doc /* Rust 守护进程 erhai-kded (ALS 自动背光) + tablet-power-guard (3 分钟电池自动 s2idle，AC 不休眠) */
    }

    part def ErhaiThermalAndTunedPolicy {
        doc /* erhai-thermal（/etc/erhai/thermal-model.json 闭环温控）+ tuned (erhai-balanced 锁 CPU 1785/1689 MHz)：尚未联动显示刷新率封顶 */
        attribute thermalFpsCapLinked : Boolean = false;
    }

    part def UserspacePolicyLayer {
        doc /* 第 2 层：Linux 用户态策略层（KWin Wayland + KScreen + erhai-kded/tablet-power-guard + erhai-thermal/tuned） */
        part compositor : KwinWaylandCompositor;
        part rateDirector : StaticDisplayModeControl;
        part kdedPowerGuard : ErhaiKdedAndPowerGuard;
        part thermalPower : ErhaiThermalAndTunedPolicy;
        port toDriver : UserspaceToDriverPort;
    }

    /* ==================== Layer 3: Mainline drm/msm Kernel Driver ==================== */

    part def DpuEncoderPhysVid {
        doc /* 主线 drm/msm Video Mode 编码器（dpu_encoder_phys_vid，与 SDE sde_encoder_phys_vid 同源）：支持标准 modeset 与 VBlank，尚未支持无黑屏 Porch DFPS */
        attribute dfpsMechanism : String = "seamless intra-family VFP fastset via DSI_TIMING_DB_MODE/FLUSH + INTF_VSYNC_PERIOD_F0 (P0-c 52a94dc77bbf); cross-family full modeset fallback";
        attribute cestaHwSleepDisabled : Boolean = true;
        port fromUserspace : ~UserspaceToDriverPort;
        port toPower : PowerVotePort;
    }

    part def DpuCorePerfAndDpu12 {
        doc /* 主线 DPU 12.0 (2-LM/2-DSC) 与 dpu_core_perf：mdp_opp_table 封顶 575 MHz 致 144 Hz (635.96 MHz) 被裁；dpu_plane.c vtotal*fps 缺陷锁死 Family A avg_bw=5.98 GB/s */
        attribute dpuHardwareRev : String = "DPU12 (0xc0000000)";
        attribute displayTopology : String = "2-LM / 2-DSC / 2-INTF (no 4-LM Quad-Pipe)";
        attribute measuredMdpClkHz : Integer = 575000000;
        attribute mdpMaxOppMHz : Integer = 575;
        attribute mode144HzStatus : String = "Filtered by dpu_crtc_mode_valid (MODE_CLOCK_HIGH: 635.96 > 575 MHz)";
        attribute bwFormulaDefect : String = "dpu_plane.c:140 uses vtotal*fps for avg_bw (P0-b target)";
        attribute uidleSupported : Boolean = false;
        attribute llccPerfUpdateSupported : Boolean = false;
    }

    part def DualDsiHostAndPhy {
        doc /* 主线双路 4-lane MIPI-DSI 控制器（ae94000.dsi / ae96000.dsi，byte0=170.32 MHz, bitclk=1.3626 GHz, DSC 1.2） */
        attribute dsiBitclkHz : Integer = 1362596336;
        port toPanel : DsiLinkPort;
    }

    part def PanelNt36536Driver {
        doc /* 主线面板驱动 panel-novatek-nt36536（csot,xn242）：P0-a 分支 c55e0efd5068 已补全 7 档并实机 0 underrun 验证 6 档；暂未暴露 CABC */
        port toBacklight : BacklightControlPort;
    }

    part def KernelDisplayDriverLayer {
        doc /* 第 3 层：Linux 主线内核显示驱动层（7.4.0-rc2-erhai-dev drm/msm + panel-novatek-nt36536） */
        part encoderVid : DpuEncoderPhysVid;
        part corePerfDpu : DpuCorePerfAndDpu12;
        part dualDsiPhy : DualDsiHostAndPhy;
        part panelDrv : PanelNt36536Driver;
        port fromUserspace : ~UserspaceToDriverPort;
        port toPanel : DsiLinkPort;
        port toBacklight : BacklightControlPort;
        port toPower : PowerVotePort;
    }

    /* ==================== Layer 1: Panel Hardware (Identical Physical Baseline) ==================== */

    part def Xn242VideoModeDdic {
        doc /* 同一块物理面板 CSOT XN242_P_D_A0024_vid（DSI Video Mode, 无片上 GRAM, 3392x2400, DSC 1.2 8bpp） */
        attribute panelName : String = "csot,xn242 / novatek,nt36536";
        attribute hasOnChipGram : Boolean = false;
        port fromDsi : ~DsiLinkPort;
    }

    part def Ktz8868BacklightIc {
        doc /* 同一颗物理外部背光 IC KTZ8868（0–2047 级，Linux 标准 backlight 子系统驱动） */
        port fromBlCtrl : ~BacklightControlPort;
    }

    part def PanelHardwareLayer {
        doc /* 第 1 层：物理显示面板层（与 Android 硬件 100% 相同） */
        part ddic : Xn242VideoModeDdic;
        part backlightIc : Ktz8868BacklightIc;
        port fromDsi : ~DsiLinkPort;
        port fromBlCtrl : ~BacklightControlPort;
    }

    /* ==================== Layer 4: SoC Power & Interconnect ==================== */

    part def IccAndRpmhVoter {
        doc /* 主线 qcom ICC (qnm_mdp -> qnm_mnoc_hf -> llcc_mc -> ebi) 与 RPMh 投票聚合器：P0-a 实测 5.98 / 4.18 GB/s 均未击穿 1708 MHz 地板 */
        port fromDriver : ~PowerVotePort;
        port toDdr : RpmhToDdrPort;
    }

    part def MdssGdscDomain {
        doc /* MDSS/DPU GDSC 电源域（pm_runtime 在 DPMS 熄屏与 s2idle 正常断电；主线暂缺显示 LLCC 动态切片调优） */
    }

    part def Lpddr5xController {
        doc /* LPDDR5X 内存控制器（P0-a 实测全 6 档亮屏 1708 MHz 占比 68.6%-98.8%；s2idle 达 99.97% 0xd4） */
        port fromRpmh : ~RpmhToDdrPort;
    }

    part def SocPowerInterconnectLayer {
        doc /* 第 4 层：SoC 电源与互联投票层（主线 qcom ICC / RPMh / MDSS GDSC / LPDDR5X） */
        part iccRpmh : IccAndRpmhVoter;
        part mdssGdsc : MdssGdscDomain;
        part ddrCtrl : Lpddr5xController;
        port fromDriver : ~PowerVotePort;
    }

    /* ==================== System Architecture & Connections ==================== */

    part linuxDisplayPowerArchitecture {
        part userspacePolicy : UserspacePolicyLayer;
        part kernelDriver : KernelDisplayDriverLayer;
        part panelHw : PanelHardwareLayer;
        part socPower : SocPowerInterconnectLayer;

        /* 顶层四层共轭端口互联（与 Android 模型拓扑 100% 对齐） */
        connect userspacePolicy.toDriver to kernelDriver.fromUserspace;
        connect kernelDriver.toPanel to panelHw.fromDsi;
        connect kernelDriver.toBacklight to panelHw.fromBlCtrl;
        connect kernelDriver.toPower to socPower.fromDriver;

        /* 内部端口直连 */
        connect socPower.iccRpmh.toDdr to socPower.ddrCtrl.fromRpmh;

        /* ==================== Requirement Allocations (satisfy — 与 Android 对齐分配对象) ==================== */

        satisfy requirement srPanel01 : SR_PANEL_01_DualDsiVideoModeDsc by panelHw.ddic;
        satisfy requirement srPanel02 : SR_PANEL_02_ConstantBitclkHvPorchDfps by panelHw.ddic;
        satisfy requirement srPanel03 : SR_PANEL_03_ExternalKtz8868Backlight by panelHw.backlightIc;
        satisfy requirement srPanel04 : SR_PANEL_04_CabcContentAdaptiveBacklight by panelHw.ddic;

        satisfy requirement srPolicy01 : SR_POLICY_01_ContentAndTouchRateArbitration by userspacePolicy.rateDirector;
        satisfy requirement srPolicy02 : SR_POLICY_02_ThermalLevelToFpsCap by userspacePolicy.thermalPower;
        satisfy requirement srPolicy03 : SR_POLICY_03_ZeroCopyOverlayRouting by userspacePolicy.compositor;

        satisfy requirement srDrv01 : SR_DRV_01_ImmediateHvPorchUpdate by kernelDriver.encoderVid;
        satisfy requirement srDrv02 : SR_DRV_02_DynamicCorePerfBwAndClk by kernelDriver.corePerfDpu;
        satisfy requirement srDrv03 : SR_DRV_03_CestaHwSleepDisabledGuard by kernelDriver.encoderVid;
        satisfy requirement srDrv04 : SR_DRV_04_OplusPanelFeatureSysfsBridge by kernelDriver.panelDrv;

        satisfy requirement srPower01 : SR_POWER_01_ScaledIccBwByRefreshRate by socPower.iccRpmh;
        satisfy requirement srPower02 : SR_POWER_02_BlankZeroBwAndGdscCollapse by socPower.mdssGdsc;
        satisfy requirement srPower03 : SR_POWER_03_SuspendDdrLpmResidency by socPower.ddrCtrl;
    }

    /* ==================== Spec42 Views ==================== */

    view architectureStructure : GeneralView {
        doc /* Linux 主线四层显示电源架构与需求分配总览图 */
        expose LinuxDisplayPowerArchitecture::**;
    }

    view architectureInterconnection : InterconnectionView {
        doc /* Linux 主线四层共轭端口互联拓扑图 (ICD / IBD) */
        expose LinuxDisplayPowerArchitecture::linuxDisplayPowerArchitecture::**;
    }

    view allocationMatrix : GridView {
        doc /* Linux 架构组件与子系统需求 satisfy 分配矩阵 */
        expose LinuxDisplayPowerArchitecture::linuxDisplayPowerArchitecture::**;
    }
}
