package LinuxDisplayPowerContext {
    doc /*
     * Module 1: System Context, Boundary (SoI vs External Systems), Stakeholders & OpsCon.
     * Target System: OnePlus Pad 2 Pro (OPD2413) — Ubuntu 26.04 LTS ARM64
     *                Kernel 7.4.0-rc2-erhai-dev (drm/msm DPU 12.0 + panel-novatek-nt36536)
     *                + KDE Plasma 6.6.7 / KWin Wayland (KWIN_USE_OVERLAYS=1)
     *                + erhai-kded / erhai-thermal / tablet-power-guard / tuned (erhai-balanced).
     *
     * 与 Android 模型 (sm8750-display-power-sysml::DisplayPowerContextAndOpsCon) 严格 1:1 同构，
     * 共享完全相同的物理硬件（SM8750 + XN242 Video Mode LCD + KTZ8868 + NT36536 + LPDDR5X），
     * 用于直接对比两套软件栈在同一硬件上的显示电源行为差异。
     */

    private import ScalarValues::*;
    private import StandardViewDefinitions::*;

    /* ==================== Stakeholders (利益相关者) ==================== */

    part def EndUser {
        doc /* 终端用户：期望 Ubuntu 桌面日常亮屏阅读与观影续航接近 Android，同时保持 120 Hz 流畅与休眠稳定。 */
    }

    part def SystemPowerArchitect {
        doc /* 系统功耗架构师：定位 1708 MHz DDR 托底与 5.98 GB/s DPU 投票根因，规划向主线移植低刷与动态功耗策略。 */
    }

    part def DisplayPortingEngineer {
        doc /* 显示驱动移植工程师：负责在 panel-novatek-nt36536、drm/msm、KWin 与 erhai-* 中落地 Porch DFPS 与零拷贝 Overlay。 */
    }

    /* ==================== External Systems (外部系统 — 与 Android 模型完全对齐) ==================== */

    part def AppAndMediaPipeline {
        doc /* 外部应用与媒体管线：Firefox 164 (qcom-iris VA-API 硬解，受 pad-linux-fixes.js 限制走 WebRender GPU RGB 合成)、Chromium (Zink)、桌面应用。 */
    }

    part def TouchInputSubsystem {
        doc /* 外部触控与键盘输入子系统（NT36536 触控 + oneplus_pogo_keyboard）：当前未与刷新率或轻载瞬时 CPU boost 联动。 */
    }

    part def Lpddr5xMemorySubsystem {
        doc /* 外部 LPDDR5X 内存子系统：亮屏因 DPU 5.98 GB/s 投票死锁 >= 1708 MHz（547/1353/1555 MHz 为 0 ticks），仅 s2idle 达 99.97% LPM 0xd4。 */
    }

    part def PmicAndThermalSubsystem {
        doc /* 外部 PMIC 供电与机身热管理（erhai-thermal 读 thermal-model.json）：当前仅调 CPU/充电档位，尚未联动显示刷新率封顶。 */
    }

    /* ==================== System-of-Interest (目标系统黑盒) ==================== */

    part def LinuxDisplayPowerSystem {
        doc /* 目标系统 (SoI)：SM8750 Ubuntu 主线 (7.4.0-rc2-erhai-dev drm/msm + KWin Wayland) 显示电源系统现状。 */
        attribute osStack : String = "Ubuntu 26.04 LTS ARM64 (Kernel 7.4.0-rc2-erhai-dev)";
        attribute panelMode : String = "INTF_MODE_VIDEO";
        attribute supportedRatesCount : Integer = 2;
        attribute seamlessDfpsSupported : Boolean = true; // P0-c verified on intra-family pure-VFP modes (52a94dc77bbf)
        attribute hwPsrSupported : Boolean = false;
    }

    /* ==================== Operational Scenarios (与 Android 4 类场景 1:1 对照) ==================== */

    use case def ActiveHighRefreshInteraction {
        doc /*
         * 场景 1（高刷交互态 — 已实现）：
         * 默认固定运行在 3392x2400@120Hz（Scale 2.66667），MDP 时钟 575 MHz，
         * DPU 在 qnm_mdp 持续投票 5977055 kB/s（5.98 GB/s），DDR 托底 1708 MHz。
         */
    }

    use case def ContentDrivenSeamlessDfps {
        doc /*
         * 场景 2（内容与空闲驱动的无缝降刷 — 当前缺失/差距点）：
         * kscreen-doctor 仅暴露 120.00 Hz 与 90.00 Hz 两档且 Vrr: incapable；
         * 切换 120 <-> 90 Hz 需完整 modeset，无 60/50/48/30 Hz VFP 扩展档位，静态画面与低帧率视频仍按 120 Hz 扫屏。
         */
    }

    use case def ThermalAndCabcPowerCapping {
        doc /*
         * 场景 3（温控阶梯降刷与 CABC 背光节能 — 部分实现）：
         * erhai-kded 已实现 ALS 自动背光（KTZ8868 0–2047），erhai-thermal 已实现闭环机身温控；
         * 但尚未接入温控限刷（120->90->60 Hz），panel-novatek-nt36536 也未暴露 CABC 模式控制。
         */
    }

    use case def ScreenOffAndSuspendCollapse {
        doc /*
         * 场景 4（熄屏与整机休眠断电 — 已实现且健康）：
         * tablet-power-guard 负责 3 分钟电池自动 s2idle（AC 不休眠）；
         * 实测 6h36m s2idle 休眠期 cxsd 与 DDR LPM 0xd4 驻留率 99.97%，掉电 ~0.3%/h。
         */
    }

    /* ==================== System Context Assembly ==================== */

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

    /* ==================== Spec42 Views ==================== */

    view contextOverview : GeneralView {
        doc /* Linux 主线 SM8750 显示电源系统上下文边界与四类运行场景总览图 */
        expose LinuxDisplayPowerContext::**;
    }
}
