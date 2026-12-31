package LinuxDisplayPowerContext {
    doc /*
     * 01_context_opscon.sysml
     * =========================================================================
     * OnePlus Pad 2 Pro (OPD2413 / erhai / SM8750) Ubuntu 26.04 LTS ARM64
     * 日常生产内核 (erhai-daily-20261231 @ 3df9589c3b1e, 7.4.0-rc2-erhai-daily-261231+)
     * 与 KWin 6.6.7+erhai6 原生显示功耗与刷新率子系统上下文与运行概念 (OpsCon)。
     * 与 Android 15 QTI SDE 模型 (DisplayPowerContextAndOpsCon) 保持 1:1 结构对齐。
     */

    private import ScalarValues::*;
    private import StandardViewDefinitions::*;

    // =========================================================================
    // 1. 利益相关方 (Stakeholders — 与 Android 模型 1:1 对齐)
    // =========================================================================
    part def EndUser {
        doc /* 终端用户：在 Ubuntu 26.04 KDE Plasma 6.6.7 下期望 120 Hz 流畅交互、无黑屏无缝降帧、视频硬件零拷贝播放与低待机/亮屏功耗。 */
    }

    part def SystemPowerArchitect {
        doc /* 系统功耗架构师：围绕 SM8750 2-LM DPU、LPDDR5X ICC 带宽、DISPCC/GPUCC/MX 电源域与 XN242 CABC 优化整机电池续航。 */
    }

    part def DisplayPortingEngineer {
        doc /* 显示子系统移植工程师：维护 Crisping2536/linux-sm8750 (erhai-daily-20261231)、kwin-erhai-overlay-patch (+erhai6) 与 erhai-cabc-drr 的上游化与 Android SDE 能力对齐。 */
    }

    // =========================================================================
    // 2. 外部系统 (External Systems — 与 Android 模型 1:1 对齐)
    // =========================================================================
    part def AppAndMediaPipeline {
        doc /*
         * 应用与媒体管线：Firefox (fix/dmabuf-yuv-plane-modifiers, pad-linux-fixes.js true/true)、
         * mpv 与桌面应用，经 qualcomm-iris-vaapi (VPU 3.5, pool=32) 输出 NV12 DMA-BUF，
         * 直通 KWin 6.6.7+erhai6 硬件 ViG 覆盖层/底层 (plane[70], zpos=0 < primary zpos=127)。
         * 注：Iris 内核侧同步修复了实例 FPS ICC 投票、1.5x AV1 VPP 时钟缩放与固件启动后带宽回落。
         */
    }

    part def TouchInputSubsystem {
        doc /*
         * 触控与输入子系统：触控/手写笔/Pogo 键盘事件同时驱动两路响应：
         * 1) KWin DrrInputEventSpy：触摸/指针/手势触发 INPUT_MAX (120 Hz, 1300 ms 保持)，键盘打字触发 TYPING (>=59 Hz, 1000 ms)；
         * 2) erhai-input-boost.service (P1-a)：输入事件驱动 CPU 轻载空闲底频 (384/1017 MHz) 瞬态提频。
         */
    }

    part def Lpddr5xMemorySubsystem {
        doc /*
         * LPDDR5X 内存子系统：接收 DPU qnm_mdp (AB 与每管线 IB 分离) 与 Iris VPU video-mem 的 RPMh ICC 投票。
         * 静态 30 Hz 下 qnm_mdp avg_bw 降至 1.21 GB/s (min_dram_ib=800 MB/s)；
         * 息屏后随 disp_cc_mdss_mdp_clk 关断与 arm-smmu 时钟 unprepare 释放 MX/CX 轨，s2idle DDR LPM 0xd4 驻留率 99.97%。
         */
    }

    part def PmicAndThermalSubsystem {
        doc /*
         * PMIC、电源档位与温控子系统：包含 MDSS GDSC、DISPCC/GPUCC、双 KTZ8868 背光 IC (BL_CFG1=0xB3 I2C x PWM 联动)、
         * tuned-ppd (UPower.PowerProfiles: balanced / power-saver / performance) 与 erhai-thermal 机身闭环温控。
         * 当前 performance 档位已联动 KWin PROFILE_LOCK (锁 120 Hz) 与 CABC 强制关闭；机身温度到刷新率上限的闭环仍待打通。
         */
    }

    // =========================================================================
    // 3. 目标系统 (System of Interest — Linux 日常内核显示子系统原型)
    // =========================================================================
    part def LinuxDisplayPowerSystem {
        doc /*
         * 目标系统 (SoI)：基于 erhai-daily-20261231 (3df9589c3b1e) 日常内核与 KWin 6.6.7+erhai6
         * 构建的 OnePlus Pad 2 Pro Linux 端到端显示功耗与刷新率管理系统。
         * 覆盖 6 档单 PLL 无缝 H/V Porch 刷新率 (120/90/60/50/48/30 Hz)、KWin 原生 DRR 调度、
         * DPU AB/IB 分离与 2-LM 时钟减半、660 MHz TURBO OPP、ViG NV12 零拷贝覆盖/底层与 QSEED4 v3.4、
         * XN242 CABC 场景联动及息屏/s2idle 全链路电源塌陷。
         */
        attribute osStack : String = "Ubuntu 26.04 LTS ARM64 (Kernel 7.4.0-rc2-erhai-daily-261231+, KWin 6.6.7+erhai6)";
        attribute kernelBranch : String = "erhai-daily-20261231";
        attribute kernelCommit : String = "3df9589c3b1e";
        attribute panelMode : String = "INTF_MODE_VIDEO";
        attribute supportedRatesCount : Integer = 6;
        attribute seamlessDfpsSupported : Boolean = true;
        attribute crossFamilySeamlessSupported : Boolean = true;
        attribute zeroCopyYuvOverlaySupported : Boolean = true;
        attribute cabcSupported : Boolean = true;
        attribute hwPsrSupported : Boolean = false;
    }

    // =========================================================================
    // 4. 核心运行场景 (Operational Scenarios — 与 Android 模型 1:1 对齐)
    // =========================================================================
    use case def ActiveHighRefreshInteraction {
        doc /*
         * 场景 1 — 高刷活跃交互：触摸、指针、手势触发 KWin DRR INPUT_MAX，无黑屏秒切 120 Hz (1300 ms 保持)；
         * 键盘打字触发 TYPING (>=59 Hz, 1000 ms)；erhai-input-boost 同步拉升 CPU 响应，CABC 维持 ui 档 (performance 档关闭)。
         */
    }

    use case def ContentDrivenSeamlessDfps {
        doc /*
         * 场景 2 — 内容驱动无缝降帧与零拷贝视频播放：KWin 原生 DrmSeamlessDrrController 通过 clean_span 节奏匹配
         * 在 120/90/60/50/48/30 Hz 间跨 Porch 族无黑屏切换 (无需 ALLOW_MODESET)；
         * 23.976/24p -> 48 Hz、25p/50p -> 50 Hz、30p/静态桌面 -> 30 Hz、60p -> 60 Hz；
         * 同步启用 plane[70] 双 ViG NV12 全屏/窗口底层零拷贝与 DPU AB/IB 按帧率缩减。
         */
    }

    use case def ThermalAndCabcPowerCapping {
        doc /*
         * 场景 3 — 场景化 CABC 与功耗/温控联动：KWin +erhai6 发布去重 drrStateChanged D-Bus 信号，
         * erhai-cabc-drr 按 1200 ms 确认 / 5000 ms 保持策略驱动 XN242 CABC (ui <-> video <-> off) 与双 KTZ8868 PWM2DIG 降载；
         * performance 档位强制 PROFILE_LOCK 与 CABC off；机身温度到刷新率上限闭环 (SR_POLICY_02) 保留为已知待补项。
         */
    }

    use case def ScreenOffAndSuspendCollapse {
        doc /*
         * 场景 4 — 息屏与 s2idle 深度塌陷：tablet-lid-charge-guard 触发 DPMS Off，KWin 广播 DISABLED (dpmsOn=false)，
         * DPU 释放全部 ICC 带宽且 disp_cc_mdss_mdp_clk (clk_branch2_ops) 关断、mdss_gdsc 塌陷，
         * arm-smmu runtime suspend unprepare 释放 gpucc 及 MX/CX 轨；电池息屏 3 min 后进入 s2idle (DDR LPM 0xd4 99.97%)。
         */
    }

    // =========================================================================
    // 5. 上下文装配体与 Spec42 视图
    // =========================================================================
    part linuxDisplayPowerContext {
        part endUser : EndUser;
        part powerArchitect : SystemPowerArchitect;
        part portingEngineer : DisplayPortingEngineer;

        part appPipeline : AppAndMediaPipeline;
        part touchInput : TouchInputSubsystem;
        part lpddr5x : Lpddr5xMemorySubsystem;
        part pmicThermal : PmicAndThermalSubsystem;

        part soi : LinuxDisplayPowerSystem;

        use case highHzInteract : ActiveHighRefreshInteraction;
        use case seamlessDfps : ContentDrivenSeamlessDfps;
        use case thermalCabc : ThermalAndCabcPowerCapping;
        use case screenOffCollapse : ScreenOffAndSuspendCollapse;
    }

    view contextOverview : GeneralView {
        doc /* Spec42 总览视图：OnePlus Pad 2 Pro 日常内核 (erhai-daily-20261231) 显示功耗系统上下文与 4 大运行场景。 */
        expose linuxDisplayPowerContext::**;
    }
}
