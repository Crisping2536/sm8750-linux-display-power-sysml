package LinuxAndroidSimilarityAndPortingMap {
    doc /*
     * Module 5: Cross-Stack Similarity Assessment & Prioritized Porting Roadmap
     *           (Android ColorOS 16 / QTI SDE vs Ubuntu 26.04 Mainline drm/msm on OPD2413).
     *
     * 基于两份同构模型与平板实测数据，按四层架构量化对比 Android 与 Linux 显示电源系统的相似程度，
     * 并拆解 P0–P3 移植工作包（每项均对应 Android 伴生模型 05_porting_modules.sysml 的实测参考模块）。
     */

    private import ScalarValues::*;
    private import StandardViewDefinitions::*;

    /* ==================== 1. Layer-by-Layer Similarity Scorecard ==================== */

    part def LayerSimilarityEntry {
        doc /* 单层架构相似度评估条目 */
        attribute layerName : String;
        attribute structuralSimilarityPct : Integer;
        attribute activePowerParityPct : Integer;
        attribute sharedBaseline : String;
        attribute primaryDivergence : String;
    }

    part def CrossStackSimilarityScorecard {
        doc /* Android SDE vs Linux drm/msm 显示电源系统四层相似度总评（结构相似度 ~67%，亮屏动态节能对齐度 ~35%） */
        attribute overallStructuralSimilarityPct : Integer = 67;
        attribute overallActivePowerParityPct : Integer = 35;
        attribute suspendPowerParityPct : Integer = 98;

        part layer1Panel : LayerSimilarityEntry {
            attribute :>> layerName = "Layer 1: Panel Hardware & DSI Link";
            attribute :>> structuralSimilarityPct = 98;
            attribute :>> activePowerParityPct = 45;
            attribute :>> sharedBaseline = "Same XN242 Video Mode LCD (no GRAM), Dual-DSI 4-lane, DSC 1.2 8bpp, 1.3626 GHz bitclk, KTZ8868 BL (2047)";
            attribute :>> primaryDivergence = "Linux panel driver only exposes 120/90 Hz (missing 60/50/48/30/144 Hz VFP modes) and no CABC DCS control";
        }

        part layer3KernelDriver : LayerSimilarityEntry {
            attribute :>> layerName = "Layer 3: Kernel Display Driver (SDE vs drm/msm)";
            attribute :>> structuralSimilarityPct = 72;
            attribute :>> activePowerParityPct = 40;
            attribute :>> sharedBaseline = "Same Qualcomm DPU 12.0 lineage (sde_encoder_phys_vid <-> dpu_encoder_phys_vid, sde_core_perf <-> dpu_core_perf), both disable CESTA HW sleep";
            attribute :>> primaryDivergence = "Linux lacks seamless H/V Porch DFPS without full modeset, UIDLE, LLCC dynamic quota update, and oplus_display CABC hooks";
        }

        part layer4SocPower : LayerSimilarityEntry {
            attribute :>> layerName = "Layer 4: SoC Power, ICC & LPDDR5X";
            attribute :>> structuralSimilarityPct = 65;
            attribute :>> activePowerParityPct = 30;
            attribute :>> sharedBaseline = "Same qnm_mdp -> qnm_mnoc_hf -> llcc_mc -> ebi ICC path, RPMh DDR OPPs (200..4761 MHz), MDSS GDSC, 99.97% s2idle LPM 0xd4";
            attribute :>> primaryDivergence = "Active screen-on ICC vote stuck at 5.98 GB/s -> DDR floor locked at 1708 MHz (547/1353/1555 MHz = 0 ticks) due to fixed 120 Hz";
        }

        part layer2UserspacePolicy : LayerSimilarityEntry {
            attribute :>> layerName = "Layer 2: Userspace Compositor & Power Policy";
            attribute :>> structuralSimilarityPct = 35;
            attribute :>> activePowerParityPct = 25;
            attribute :>> sharedBaseline = "Both have hardware overlay capability (HWC vs KWIN_USE_OVERLAYS=1), ALS auto-brightness, and closed-loop thermal daemon";
            attribute :>> primaryDivergence = "Linux lacks DisplayModeDirector auto-DFPS, thermal-to-FPS cap link, Firefox direct YUV ViG overlay, and event-driven input boost (erhai-balanced locks CPU floor)";
        }
    }

    /* ==================== 2. Prioritized Porting Work Packages (P0–P3) ==================== */

    part def PortingWorkPackage {
        doc /* 面向主线 Linux 的显示电源移植工作包 */
        attribute priority : String;
        attribute targetLinuxComponent : String;
        attribute androidReferenceSource : String;
        attribute expectedPowerImpact : String;
    }

    part def PortingRoadmap {
        doc /* 基于硬件实测纠偏后的 P0–P3 移植路线图（放弃不存在的 LCD PSR，聚焦 VFP 降刷、带宽释放与零拷贝视频） */

        part p0FamilyAVfpModes : PortingWorkPackage {
            attribute :>> priority = "P0";
            attribute :>> targetLinuxComponent = "panel-novatek-nt36536 + drm/msm dpu_encoder_phys_vid";
            attribute :>> androidReferenceSource = "dtbo_a FamilyA (120/60/30 Hz: identical H-porch 50/64/32, VBP=230, VFP=26/2684/8000, bitclk=1.3626 GHz)";
            attribute :>> expectedPowerImpact = "High — halves/quarters scanout rate & DPU ICC bandwidth vote on static/reading/video, unlocking DDR < 1708 MHz";
        }

        part p1UserspaceRateAndThermal : PortingWorkPackage {
            attribute :>> priority = "P1";
            attribute :>> targetLinuxComponent = "erhai-kded / erhai-thermal + KWin D-Bus / Wayland output rate + input-boost daemon";
            attribute :>> androidReferenceSource = "vendor/etc/display/thermallevel_to_fps.xml + vendor/etc/powerhint.xml + init.kernel.post_boot-sun_default_6_2.sh";
            attribute :>> expectedPowerImpact = "High — enables idle/video auto-step-down (120->60->30 Hz), thermal FPS cap, and releases erhai-balanced CPU min-freq lock (1785/1689 -> 384/1017 MHz)";
        }

        part p2ZeroCopyYuvAndCabc : PortingWorkPackage {
            attribute :>> priority = "P2";
            attribute :>> targetLinuxComponent = "KWin/Firefox DMABufSurfaceYUV modifier handling + panel-novatek-nt36536 CABC sysfs";
            attribute :>> androidReferenceSource = "SurfaceFlinger/HWC ViG YUV Overlay + dtbo_a cabc-{off,ui,still,video} DSI LP commands";
            attribute :>> expectedPowerImpact = "Medium-High — eliminates GPU YUV->RGB conversion during video playback and reduces LCD backlight draw via CABC";
        }

        part p3DpuUidleAndLlcc : PortingWorkPackage {
            attribute :>> priority = "P3";
            attribute :>> targetLinuxComponent = "drm/msm dpu_core_perf (UIDLE & LLCC quota tuning)";
            attribute :>> androidReferenceSource = "vendor_dlkm_a/lib/modules/msm_drm.ko (sde_core_perf_crtc_update_uidle / _llcc) + DPU12__.xml";
            attribute :>> expectedPowerImpact = "Medium — further trims DPU active power and DDR fetch traffic once low-Hz scanout is in place";
        }
    }

    /* ==================== Comparison Assembly ==================== */

    part similarityAndPortingModel {
        part scorecard : CrossStackSimilarityScorecard;
        part roadmap : PortingRoadmap;
    }

    /* ==================== Spec42 Views ==================== */

    view similarityOverview : GeneralView {
        doc /* Android vs Linux 显示电源系统四层相似度评估与 P0–P3 移植路线图 */
        expose LinuxAndroidSimilarityAndPortingMap::**;
    }
}
