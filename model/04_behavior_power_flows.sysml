package LinuxDisplayPowerBehavior {
    doc /*
     * Module 4: Dynamic Behavior — Mainline Linux Display Power State Machine & Action Flows.
     *
     * 与 Android 模型 (DisplayPowerBehaviorAndStateMachine) 保持相同五态与四条动作流骨架，
     * 清晰暴露当前 Linux 缺失的状态迁移（无 Porch 低刷态、无温控降刷态）与行为差异。
     */

    private import ScalarValues::*;
    private import StandardViewDefinitions::*;

    /* ==================== Trigger Events ==================== */

    attribute def ManualRateSwitch90Or120Event {
        doc /* 用户在 KDE 显示设置手动切换 120 Hz <-> 90 Hz（触发完整 DRM modeset） */
    }

    attribute def ScreenBlankEvent {
        doc /* 电源键、合盖或空闲超时触发 DPMS 关闭 */
    }

    attribute def ScreenWakeEvent {
        doc /* 按键/键盘/开盖触发 DPMS 唤醒 */
    }

    attribute def BatteryIdleSuspendEvent {
        doc /* tablet-power-guard 电池 3 分钟自动触发 s2idle（AC 供电永不触发） */
    }

    attribute def SystemResumeEvent {
        doc /* RTC/按键唤醒系统退出 s2idle */
    }

    /* ==================== 1. Mainline Linux Display Power State Machine ==================== */

    state def LinuxDisplayPowerStateMachine {
        doc /* 当前 Ubuntu 主线 (7.4.0-rc2-erhai-dev) 显示功耗状态机（对比 Android 缺少自动低刷与温控限刷迁移） */

        entry; then activeFixed120Hz;

        state activeFixed120Hz {
            doc /* 默认固定 120 Hz 活跃扫描态：mdp_clk=575 MHz，qnm_mdp=5977055 kB/s，DDR >= 1708 MHz（即使静止不动也不降频）。 */
        }

        state activeManual90Hz {
            doc /* 手动 90 Hz 扫描态：需完整 modeset 切换，无 60/50/48/30 Hz 自动降刷，仍持续扫屏投票高带宽。 */
        }

        state dpmsBlankCollapsed {
            doc /* 熄屏断电态：停止 Video Mode 扫屏，dpu_core_perf_crtc_release_bw 撤除 ICC 票，MDSS GDSC 断电。 */
        }

        state suspendS2Idle {
            doc /* 整机 s2idle 休眠态：实测 cxsd + DDR LPM 0xd4 驻留 99.97%（耗电 ~0.3%/h）。 */
        }

        transition manual120To90
            first activeFixed120Hz
            accept ManualRateSwitch90Or120Event
            then activeManual90Hz;

        transition manual90To120
            first activeManual90Hz
            accept ManualRateSwitch90Or120Event
            then activeFixed120Hz;

        transition active120ToBlank
            first activeFixed120Hz
            accept ScreenBlankEvent
            then dpmsBlankCollapsed;

        transition active90ToBlank
            first activeManual90Hz
            accept ScreenBlankEvent
            then dpmsBlankCollapsed;

        transition blankToActive120
            first dpmsBlankCollapsed
            accept ScreenWakeEvent
            then activeFixed120Hz;

        transition blankToSuspend
            first dpmsBlankCollapsed
            accept BatteryIdleSuspendEvent
            then suspendS2Idle;

        transition suspendToBlank
            first suspendS2Idle
            accept SystemResumeEvent
            then dpmsBlankCollapsed;
    }

    /* ==================== 2. Action Flow 1: Full Modeset Rate Switch (vs Android Seamless DFPS) ==================== */

    action def FullModesetRateSwitchFlow {
        doc /* 动作流 1（对比 Android SeamlessHvPorchDfpsFlow）：当前仅支持手动 120 <-> 90 Hz 完整 modeset */

        action userSelectsModeInKscreen {
            doc /* Step 1: 用户手动在 KScreen 选择 90 Hz 或 120 Hz（无自动内容/空闲仲裁） */
        }
        action kwinFullAtomicModeset {
            doc /* Step 2: KWin 发起 allow_modeset 完整原子提交，短暂停扫重建链路 */
        }
        action dpuReconfigureAndRecalcBw {
            doc /* Step 3: dpu_encoder_phys_vid 重新配置时序并由 dpu_core_perf_crtc_update 重算带宽 */
        }

        first start;
        then userSelectsModeInKscreen;
        then kwinFullAtomicModeset;
        then dpuReconfigureAndRecalcBw;
        then done;
    }

    /* ==================== 3. Action Flow 2: Firefox WebRender RGB Overlay (vs Android Zero-Copy YUV) ==================== */

    action def FirefoxWebRenderRgbOverlayFlow {
        doc /* 动作流 2（对比 Android VideoZeroCopyOverlayFlow）：受限于多平面 YUV modifier 冲突，需 GPU 转 RGB */

        action irisVaapiDecodeYuv {
            doc /* Step 1: qcom-iris + qualcomm-iris-vaapi 硬解输出 YUV DMA-BUF */
        }
        action webrenderGpuConvertToRgb {
            doc /* Step 2: 因 pad-linux-fixes.js 关闭 webrender.compositor，Firefox 由 Adreno 830 GPU 将 YUV 渲染为 AR30 UBWC RGB */
        }
        action kwinRgbOverlayScanout {
            doc /* Step 3: KWin (KWIN_USE_OVERLAYS=1) 将 RGB 平面送入 DPU Overlay，屏幕仍以固定 120 Hz 扫屏 */
        }

        first start;
        then irisVaapiDecodeYuv;
        then webrenderGpuConvertToRgb;
        then kwinRgbOverlayScanout;
        then done;
    }

    /* ==================== 4. Action Flow 3: Static 120Hz Bandwidth Lock ==================== */

    action def StaticDpuBandwidthLockFlow {
        doc /* 动作流 3：静态亮屏下 DDR 死锁 1708 MHz 的因果链 */

        action continuous120HzVideoScanout {
            doc /* Step 1: 无 GRAM 的 Video Mode LCD 必须按当前 120 Hz 持续每帧扫描 3392x2400 */
        }
        action constantMdpIccVote {
            doc /* Step 2: dpu_core_perf 在 qnm_mdp 持续维持 5977055 kB/s (5.98 GB/s) 平均带宽投票 */
        }
        action ddrFloorLockedAt1708MHz {
            doc /* Step 3: RPMh 聚合后将 LPDDR5X 锁在 >= 1708 MHz，547/1353/1555 MHz 全程 0 ticks */
        }

        first start;
        then continuous120HzVideoScanout;
        then constantMdpIccVote;
        then ddrFloorLockedAt1708MHz;
        then done;
    }

    /* ==================== 5. Action Flow 4: DPMS Blank & s2idle Collapse (Matches Android) ==================== */

    action def DpmsAndS2IdleCollapseFlow {
        doc /* 动作流 4（与 Android DpmsBlankCollapseFlow 高度一致）：熄屏与 s2idle 深度断电 */

        action disableBacklightAndPanel {
            doc /* Step 1: 关闭 KTZ8868 背光并执行 panel-novatek-nt36536 unprepare */
        }
        action stopDpuAndReleaseBw {
            doc /* Step 2: 停 Video 扫屏，dpu_core_perf_crtc_release_bw 撤除全部 ICC 带宽票并关闭 MDSS GDSC */
        }
        action enterS2IdleDdrLpm {
            doc /* Step 3: tablet-power-guard 触发 s2idle，cxsd + DDR LPM 0xd4 驻留 99.97% */
        }

        first start;
        then disableBacklightAndPanel;
        then stopDpuAndReleaseBw;
        then enterS2IdleDdrLpm;
        then done;
    }

    /* ==================== Behavior Instance Container ==================== */

    part linuxDisplayPowerBehaviorModel {
        state linuxPowerSm : LinuxDisplayPowerStateMachine;
        action modesetSwitch : FullModesetRateSwitchFlow;
        action firefoxVideo : FirefoxWebRenderRgbOverlayFlow;
        action staticBwLock : StaticDpuBandwidthLockFlow;
        action dpmsCollapse : DpmsAndS2IdleCollapseFlow;
    }

    /* ==================== Spec42 Views ==================== */

    view powerStatesView : StateTransitionView {
        doc /* Linux 主线显示功耗状态机图 */
        expose LinuxDisplayPowerBehavior::LinuxDisplayPowerStateMachine::**;
    }

    view modesetFlowView : ActionFlowView {
        doc /* Linux 手动 modeset 切频动作流图 */
        expose LinuxDisplayPowerBehavior::FullModesetRateSwitchFlow::**;
    }

    view firefoxVideoFlowView : ActionFlowView {
        doc /* Linux Firefox WebRender RGB Overlay 动作流图 */
        expose LinuxDisplayPowerBehavior::FirefoxWebRenderRgbOverlayFlow::**;
    }

    view staticBwLockFlowView : ActionFlowView {
        doc /* Linux 亮屏 DDR 1708 MHz 锁频因果链动作流图 */
        expose LinuxDisplayPowerBehavior::StaticDpuBandwidthLockFlow::**;
    }
}
