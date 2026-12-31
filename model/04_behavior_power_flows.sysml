package LinuxDisplayPowerBehavior {
    doc /*
     * 04_behavior_power_flows.sysml
     * =========================================================================
     * OnePlus Pad 2 Pro (OPD2413 / SM8750) 日常生产内核 (erhai-daily-20261231)
     * 与 KWin 6.6.7+erhai6 原生 Seamless DRR / 硬件 ViG 底层 / CABC / 电源域塌陷
     * 状态机与 4 条核心行为流 (与 Android SDE 模型 04_behavior_idle_pc.sysml 1:1 对齐)。
     */

    private import ScalarValues::*;
    private import StandardViewDefinitions::*;

    // =========================================================================
    // 1. 状态转换触发事件 (Trigger Events)
    // =========================================================================
    attribute def InputOrProbeEvent {
        doc /* 触摸/指针/手势 (DrrInputEventSpy) 或窗口切换/gap>500ms 触发 INPUT_MAX (1300 ms) / PROBE_BOOST (2500 ms)。 */
    }

    attribute def TypingInputEvent {
        doc /* 键盘按键 (keyboardKey) 触发 TYPING 状态，保持 >=59 Hz (1000 ms) 且不降级活跃 INPUT_MAX。 */
    }

    attribute def VideoCadenceMatchEvent {
        doc /* 主导视频区域 >=15% 通过 clean_span 节奏匹配 (23.976/24p->48, 25/50p->50, 30p->30, 60p->60 Hz) 触发 VIDEO_MATCH。 */
    }

    attribute def IdleGraceTimeoutEvent {
        doc /* 超过 idleGrace=1800 ms + 降档冷却 2000 ms 无显著画面更新 (<=0.5% 微小低频更新忽略) 触发 IDLE (30 Hz, 停表零唤醒)。 */
    }

    attribute def PerformanceProfileLockEvent {
        doc /* UPower.PowerProfiles 切换至 performance 或 VRR 接管，触发 PROFILE_LOCK / VRR_YIELD 锁定目标高刷并关闭 CABC。 */
    }

    attribute def ScreenBlankEvent {
        doc /* 电源键短按、15 s 锁屏超时或霍尔翻盖闭合，经 tablet-lid-charge-guard 触发 DPMS Off (KWin DISABLED, dpmsOn=false)。 */
    }

    attribute def ScreenWakeEvent {
        doc /* 电源键/翻盖打开触发 DPMS On，恢复 120 Hz 交互态、DPU/DSI 时钟及 erhai-kded PowerGate。 */
    }

    attribute def BatteryIdleSuspendEvent {
        doc /* 电池模式下息屏维持 3 min，tablet-lid-charge-guard 触发系统进入 s2idle (AC/USB 供电不挂起)。 */
    }

    attribute def SystemResumeEvent {
        doc /* 外部唤醒中断退出 s2idle 回到息屏待唤醒态或直接亮屏。 */
    }

    // =========================================================================
    // 2. 日常内核显示功耗与 DRR 状态机 (LinuxDisplayPowerStateMachine)
    // =========================================================================
    state def LinuxDisplayPowerStateMachine {
        doc /*
         * 6 态显示功耗与刷新率状态机：
         * 覆盖 KWin +erhai6 原生 DRR 活跃交互态、打字保底态、视频节奏匹配态、30 Hz 零唤醒静态空闲态，
         * 以及 DPMS 息屏塌陷态 (disp_cc_mdss_mdp_clk=0 + arm-smmu MX/CX off) 与 s2idle 深度休眠态。
         */

        entry; then activeInteractive120Hz;

        state activeInteractive120Hz {
            doc /* INPUT_MAX / PROBE_BOOST / PROFILE_LOCK：120 Hz 无缝高刷，2-LM mode_clk 540.96 MHz (x1.05 -> 575 MHz OPP)，CABC=ui (performance 档为 off)。 */
        }

        state typingFloor60Hz {
            doc /* TYPING：键盘输入保底 >=59 Hz (60 Hz, 1000 ms 保持)，qnm_mdp avg_bw ~2.42 GB/s，CABC=ui。 */
        }

        state videoCadenceMatched {
            doc /* VIDEO_MATCH：跨 Porch 族无缝切至 48/50/60/30 Hz，plane[70] 双 ViG NV12 零拷贝，erhai-cabc-drr 1200 ms 确认后切 cabc=video (23.976p@48Hz 实测 1.850 W, 417 MHz MDP, 2.17 GB/s)。 */
        }

        state staticIdle30Hz {
            doc /* IDLE：无缝降至 30 Hz (29999 mHz)，settledInIdle 停表零定时唤醒，qnm_mdp avg_bw=1.21 GB/s，实测 1.729 W (-37.2% vs 固定 120 Hz)，CABC=ui。 */
        }

        state dpmsBlankCollapsed {
            doc /* DISABLED (dpmsOn=false)：DPU 带宽归零、disp_cc_mdss_mdp_clk enable_count=0、mdss_gdsc 塌陷，arm-smmu unprepare 释放 gpucc 及 MX/CX 轨至 off-0 (0)。 */
        }

        state suspendS2Idle {
            doc /* 电池息屏 3 min 进入 s2idle：DDR LPM 0xd4 驻留率 99.97% (~0.3%/h 待机耗电)。 */
        }

        transition interactToTyping
            first activeInteractive120Hz
            accept TypingInputEvent
            then typingFloor60Hz;

        transition interactToVideo
            first activeInteractive120Hz
            accept VideoCadenceMatchEvent
            then videoCadenceMatched;

        transition interactToIdle
            first activeInteractive120Hz
            accept IdleGraceTimeoutEvent
            then staticIdle30Hz;

        transition typingToInteract
            first typingFloor60Hz
            accept InputOrProbeEvent
            then activeInteractive120Hz;

        transition typingToIdle
            first typingFloor60Hz
            accept IdleGraceTimeoutEvent
            then staticIdle30Hz;

        transition videoToInteract
            first videoCadenceMatched
            accept InputOrProbeEvent
            then activeInteractive120Hz;

        transition videoToIdle
            first videoCadenceMatched
            accept IdleGraceTimeoutEvent
            then staticIdle30Hz;

        transition idleToInteract
            first staticIdle30Hz
            accept InputOrProbeEvent
            then activeInteractive120Hz;

        transition idleToTyping
            first staticIdle30Hz
            accept TypingInputEvent
            then typingFloor60Hz;

        transition idleToVideo
            first staticIdle30Hz
            accept VideoCadenceMatchEvent
            then videoCadenceMatched;

        transition videoToLock
            first videoCadenceMatched
            accept PerformanceProfileLockEvent
            then activeInteractive120Hz;

        transition idleToLock
            first staticIdle30Hz
            accept PerformanceProfileLockEvent
            then activeInteractive120Hz;

        transition activeToBlank
            first activeInteractive120Hz
            accept ScreenBlankEvent
            then dpmsBlankCollapsed;

        transition videoToBlank
            first videoCadenceMatched
            accept ScreenBlankEvent
            then dpmsBlankCollapsed;

        transition idleToBlank
            first staticIdle30Hz
            accept ScreenBlankEvent
            then dpmsBlankCollapsed;

        transition blankToActive
            first dpmsBlankCollapsed
            accept ScreenWakeEvent
            then activeInteractive120Hz;

        transition blankToSuspend
            first dpmsBlankCollapsed
            accept BatteryIdleSuspendEvent
            then suspendS2Idle;

        transition suspendToBlank
            first suspendS2Idle
            accept SystemResumeEvent
            then dpmsBlankCollapsed;
    }

    // =========================================================================
    // 3. 四条核心行为流 (与 Android SDE 模型 4 条流程 1:1 对齐)
    // =========================================================================
    action def SeamlessHvPorchDfpsFlow {
        doc /* 流程 1 — 跨 Porch 族无黑屏单 PLL 无缝刷新率切换 (KWin 0007/0008 + Linux 4-patch 链)。 */

        action kwinDrrSelectsTargetMode {
            doc /* DrmSeamlessDrrController 评估输入/打字/视频节奏/空闲与档位，调用 DrmOutput::setSeamlessMode() 附加 MODE_ID (无 ALLOW_MODESET)。 */
        }

        action atomicCheckNegotiation {
            doc /* dpu_crtc_check_seamless_mode_switch() 串联 panel_bridge (csot_xn242_can_seamless_mode_switch) 与 dsi_mgr (pclk_tol=1000 Hz, 88 Hz 跨族差通过)，清除 mode_changed 转为 fastset。 */
        }

        action doubleBufferedTimingCommit {
            doc /* kickoff 阶段主->从 DSI 写 REG_DSI_TIMING_DB_MODE (0x1e8) + 6 时序寄存器 + REG_DSI_TIMING_FLUSH (0x1e4)，DPU 执行 hw_intf->ops.update_timing() 与 programmable_fetch_config()，异常则 70 ms 回滚。 */
        }

        action vsyncLatchAndPerfUpdate {
            doc /* 下一 VSYNC 硬件锁存新 Porch (0 underrun)，commit_done 清零 TIMING_DB_MODE，同步生效按需 AB/IB 与 2-LM 减半后的 mode_clk。 */
        }

        first start;
        then kwinDrrSelectsTargetMode;
        then atomicCheckNegotiation;
        then doubleBufferedTimingCommit;
        then vsyncLatchAndPerfUpdate;
        then done;
    }

    action def ZeroCopyVigVideoOverlayFlow {
        doc /* 流程 2 — Iris VPU 3.5 硬解到 DPU plane[70] 双 ViG NV12 零拷贝覆盖/底层管线。 */

        action irisVpuDecodeAndVote {
            doc /* qualcomm-iris-vaapi (pool=32) 驱动 VPU 3.5 硬解 NV12 DMA-BUF；内核按实例 FPS 投票 ICC、AV1 1.5x VPP 时钟缩放，且固件启动后立即释放 15 GB/s 引导投票。 */
        }

        action kwinUnderlayAndZorderCheck {
            doc /* KWin +erhai6 (0003-0006) 跳过软件 ColorClamp、允许 SDR BT.1886 与 PreferEfficiency 偶对齐分数缩放，将视频分配至 plane[70] (zpos=0 < primary 127) 并启用全屏 UI Z-order 防反转保护。 */
        }

        action dpuVigCscAndQseed4Scanout {
            doc /* DPU12 ViG SSPP 应用 COLOR_ENCODING/COLOR_RANGE 硬件 CSC 与 QSEED4 v3.4 (H=7/V=3 预载及连续相位)，4K60 分裂 ViG 由 660 MHz TURBO OPP 兜底，直接混合输出至 DSI。 */
        }

        first start;
        then irisVpuDecodeAndVote;
        then kwinUnderlayAndZorderCheck;
        then dpuVigCscAndQseed4Scanout;
        then done;
    }

    action def SceneDrivenCabcAndThermalFlow {
        doc /* 流程 3 — KWin drrStateChanged D-Bus 信号驱动 XN242 CABC 与双 KTZ8868 PWM 联动。 */

        action kwinEmitsDrrStateSignal {
            doc /* KWin +erhai6 (0009) 去重广播 org.kde.KWin.SeamlessModeTest.drrStateChanged (outputName=DSI-1, dpmsOn, sessionActive, reason, hasDominantVideo, powerProfile)。 */
        }

        action cabcDaemonPolicyArbitration {
            doc /* erhai-cabc-drr.service 评估场景：performance/PROFILE_LOCK 强制 off；主导视频 1200 ms 确认切 video 并保持 5000 ms 防闪烁；桌面/空闲维持 ui。 */
        }

        action ddicCabcAndBacklightMultiply {
            doc /* 写 /sys/bus/mipi-dsi/devices/ae94000.dsi.0/cabc_mode，nt36536 经主 DSI 下发 LP DCS (0xff 0x10; 0xfb 0x01; 0x55)，双 KTZ8868 自动 I2C x PWM 降载 (PWM2DIG 2047->1897)。 */
        }

        first start;
        then kwinEmitsDrrStateSignal;
        then cabcDaemonPolicyArbitration;
        then ddicCabcAndBacklightMultiply;
        then done;
    }

    action def DpmsAndS2IdleCollapseFlow {
        doc /* 流程 4 — 息屏 DPMS Off、DISPCC/SMMU 电源轨塌陷与电池 3 min s2idle 休眠。 */

        action userspaceDpmsOffAndGatePause {
            doc /* tablet-lid-charge-guard 触发 DPMS Off，KWin 广播 DISABLED (dpmsOn=false)，erhai-kded PowerGate 暂停 ALS 与传感轮询。 */
        }

        action dispccGdscAndSmmuCollapse {
            doc /* DPU 释放 qnm_mdp 带宽至 0、disp_cc_mdss_mdp_clk (clk_branch2_ops) enable_count=0、mdss_gdsc 塌陷；arm-smmu runtime suspend 执行 clk_bulk_disable_unprepare() 释放 gpucc 与 MX/CX 轨。 */
        }

        action enterBatteryS2Idle {
            doc /* 电池息屏 3 min 后进入 s2idle，DDR LPM 0xd4 驻留率达 99.97% (~0.3%/h)。 */
        }

        first start;
        then userspaceDpmsOffAndGatePause;
        then dispccGdscAndSmmuCollapse;
        then enterBatteryS2Idle;
        then done;
    }

    // =========================================================================
    // 4. 行为装配体与 Spec42 视图
    // =========================================================================
    part linuxDisplayPowerBehaviorModel {
        state linuxPowerSm : LinuxDisplayPowerStateMachine;
        action seamlessDfpsFlow : SeamlessHvPorchDfpsFlow;
        action zeroCopyVideoFlow : ZeroCopyVigVideoOverlayFlow;
        action cabcThermalFlow : SceneDrivenCabcAndThermalFlow;
        action dpmsCollapseFlow : DpmsAndS2IdleCollapseFlow;
    }

    view powerStatesView : StateTransitionView {
        doc /* 状态机视图：6 态日常内核显示功耗与 KWin 原生 DRR 状态迁移。 */
        expose linuxDisplayPowerBehaviorModel::linuxPowerSm::**;
    }

    view seamlessDfpsFlowView : ActionFlowView {
        doc /* 动作流视图 1：跨 Porch 族单 PLL 无缝 H/V Porch 刷新率切换链路。 */
        expose linuxDisplayPowerBehaviorModel::seamlessDfpsFlow::**;
    }

    view zeroCopyVideoFlowView : ActionFlowView {
        doc /* 动作流视图 2：Iris VPU 3.5 -> KWin +erhai6 -> DPU plane[70] 双 ViG NV12 零拷贝管线。 */
        expose linuxDisplayPowerBehaviorModel::zeroCopyVideoFlow::**;
    }

    view cabcThermalFlowView : ActionFlowView {
        doc /* 动作流视图 3：KWin drrStateChanged -> erhai-cabc-drr -> XN242 CABC -> KTZ8868 联动流。 */
        expose linuxDisplayPowerBehaviorModel::cabcThermalFlow::**;
    }
}
