# SM8750 Linux Display Power Management (SysML v2 / Spec42)

基于 **INCOSE Systems Engineering Handbook 5th Edition / ISO/IEC/IEEE 15288** 方法论，使用 **SysML v2 (`spec42`)** 对 OnePlus Pad 2 Pro（`OPD2413`，高通 `SM8750`）**Ubuntu 26.04 LTS ARM64（主线内核 `7.4.0-rc2-erhai-dev` + `drm/msm` DPU 12.0 + KWin Wayland + `erhai-*` 守护进程）** 的显示电源管理系统进行实测建模。

本仓库与 Android 侧参考模型 **[`Crisping2536/sm8750-display-power-sysml`](https://github.com/Crisping2536/sm8750-display-power-sysml)** 保持严格 **1:1 四层同构、共轭端口契约与需求编号对齐**。

## v0.9.0 实机更新（P2-a3 KWin `6.6.7` + Firefox + VA-API 零拷贝 ViG Overlay 全链路闭环上线）

在日常内核 `7.4.0-rc2-erhai-daily-261228+`（`eb89148a32ec`）上彻底打通 Firefox 与 `mpv` 标准 `BT.709 Limited` 视频的 DPU `plane[70]` 双 ViG 硬件 Overlay 零拷贝直通，并已保留为日常生产配置：
- **四处跨栈根因修复与部署**：
  1. **KWin `6.6.7`（`4:6.6.7-0ubuntu0.1+erhai1`，`apt-mark hold`）**：`Crisping2536/kwin-erhai-overlay-patch`（`main` @ `c9880b80a6e6`）在目标 DRM 平面具备硬件 `COLOR_RANGE=Limited` 时跳过软件 `ColorClamp`，并在无 DRM 1D LUT 时通过显式开关 `KWIN_DRM_ALLOW_SDR_BT1886_OVERLAY=1`（`~/.config/environment.d/96-kwin-overlay.conf`）放行 SDR `BT.1886 ≈ gamma2.2` 直通（默认关闭，原厂回滚包保留在 `/var/backups/kwin-stock-6.6.7/`）；
  2. **Firefox `FFmpegVideoFramePool` 错帧跳动修复**：`Crisping2536/firefox`（`fix/dmabuf-yuv-plane-modifiers` @ `0854c46688f6`）改按内核 DMA-BUF `fstat().st_ino`（`ComputeDMABufKey`）复用 `DMABufSurfaceYUV`，解决 `qualcomm-iris-vaapi` Direct 模式复用 `VASurfaceID` 导致 `BorrowExternalBuffer()` 命中过期 `wl_buffer` 的问题；
  3. **Firefox `NativeLayerWaylandExternal` 表面钉死泄漏修复**：`BorrowExternalBuffer()` 缓存命中入口主动全量清扫 `CheckForRecycle()` 并将 `sMaxWaylandBufferHolders` 由 `30` 增至 `36`（`/opt/firefox-custom/libxul.so`，`pad-linux-fixes.js` 已正式启用 `true/true`）；
  4. **`qualcomm-iris-vaapi` AV1 捕获池扩容**：`Crisping2536/qualcomm-iris-vaapi`（`fix/av1-capture-pool-32` @ `4fcbda4cb093`）将 `kUndeclaredSurfaceCount` 从 `17`（`pool=21`）提高至 `28`（`pool=32`，ARM64 原生单测 **39/39 PASS**），消除 AV1 播放 6–8 s 时的 `surface sync timeout`；
- **稳定性与纯电池终极 A/B 功耗验收**（`USB=0`、`WLS=0`、`BL=467/2047`、2 Hz、`erhai-auto-dfps` + `erhai-input-boost` 均 `active`，4 路 `BT.709 Limited` 全项 `plane[70]` **100%**、`0` 超时、`0` 跳帧、`underrun = 0/0`）：
  - **H.264 1080p30**：`2.427 W`（P2-a2 GL）→ **`1.669 W`**（**`-0.758 W / -31.2%`**）；
  - **H.264 1080p60**：`1.965 W` → **`1.576 W`**（**`-0.389 W / -19.8%`**，低于 `mpv` 基线 `1.679 W`）；
  - **AV1 1080p30**：`1.720 W`（同场 OFF `1.718 W`）→ **`1.623 W`**（**`-0.097 W / -5.6%`**）；
  - **AV1 1080p60**：`1.999 W`（同场 OFF `1.981 W`）→ **`1.672 W`**（**`-0.327 W / -16.4%`**，GPU 均频 `191.3 → 160.0 MHz`，低于 `mpv` 基线 `2.010 W`）。

## v0.8.0 实机更新（P2-a2 Firefox `DMABufSurfaceYUV` 修复、`qualcomm-iris-vaapi#30` 对齐与 KWin Gate 2 因果隔离）

在日常内核 `7.4.0-rc2-erhai-daily-261228+`（`erhai-daily-20261228` @ `eb89148a32ec`）上完成 P2-a2 全链路验证：
- **`qualcomm-iris-vaapi#30` 上游对齐**：`Crisping2536/qualcomm-iris-vaapi` `main` fast-forward 至上游合并提交 `60333c4f4f89`，ARM64 原生编译（163/163）部署至 `/usr/local/lib/iris-vaapi/v4l2_drv_video.so`（`95-iris-av1.conf` 启用 `V4L2_VA_UNVERIFIED_PLATFORM=1`、`V4L2_VA_AV1_FORCE_SHOWN=1`），`mpv` AV1 `plane[70]` ViG Overlay 无回归；
- **Firefox Protocol Error 4 根因修复**：`Crisping2536/firefox` 分支 `fix/dmabuf-yuv-plane-modifiers`（`1aa9311fc376`，`DMABufSurface.{h,cpp}` `+111/-27`，增量构建 0 告警）统一多平面 modifier 并提供 `DRM_FORMAT_MOD_LINEAR` 回退与 `CreateWlBuffer()` 防线；HW VA-API 与 SW 软解对抗（H.264 432/432 帧、AV1 275/275 帧，双平面统一 `QCOM_TILED3`）均实现 `0 Protocol Error 4`、`0 花屏`、`0/0 underrun`；
- **Gate 2 三组因果隔离（确认推进 P2-a3 KWin `6.6.7`）**：
  - `BT.709 Full + sRGB` 片源在 Firefox `NativeLayerWayland` 下**直接命中 `plane[70]`**（`NV12 mod=0x0`、`imported=yes`、双 ViG `sspp_0+sspp_1`、`underrun=0/0`）；
  - 标准网页视频（`BT.709 Limited + BT.1886`）仅被 KWin `6.6.7`（`colorpipeline.cpp:82` `ColorClamp` + `BT.1886 -> gamma2.2` TF）拦截并退化为 10-bit `AR30` GPU 合成，导致纯电池功耗反增 `+35.6% ~ +56.3%`（`2.427 -> 3.351 W` / `1.965 -> 2.689 W` / `1.720 -> 2.689 W` / `1.999 -> 2.711 W`，GPU 均频 `160 -> 314–417 MHz`）；
  - 日常配置保留修复后的 `libxul.so`，暂将 `pad-linux-fixes.js` 保持 `false/false`，待 **P2-a3**（KWin `6.6.7` 补丁）落地后开启。

## v0.7.0 实机更新（P2-a1 DPU `COLOR_ENCODING`/`COLOR_RANGE` 与 `mpv` ViG 硬件 Overlay 零拷贝验证）

在 `Crisping2536/linux-sm8750` 独立单主题分支 `display/dpu-plane-color-props`（`e01f6ca37ab4e8d80170731a75706051d5700d85`，基于 `main` `e87020348141`，1:1 回移上游 LKML `02049.html`，BT.601 + BT.709 Limited/Full，不含 BT.2020）完成非破坏性 RAM-boot 实机验证（`7.4.0-rc2-p2a1-yuv+`，零内核异常）：
- **DRM 平面属性与 ViG 直通**：全部 10 个虚拟平面暴露 `COLOR_ENCODING` / `COLOR_RANGE`；定位 KWin `6.6.7`（`colorpipeline.cpp:82`）对 Limited 范围插入 `ColorClamp` 及 `bt.1886 -> gamma2.2` TF 转换阻断直通的根因，配合 `--vf=format=colorlevels=full:gamma=gamma2.2` 后 `mpv --hwdec=vaapi --vo=dmabuf-wayland` 成功命中 `plane[70]` `NV12`（双 ViG 管线 `sspp_0 + sspp_1`）；
- **拔线纯电池放电三方 A/B 实测**（`USB=0`、`CAP=79%`、恒定亮度 `BL=467/2047`、10 s @ 2 Hz、全 14 组 `intf:1/2 underrun = 0/0`；空载 `30 Hz = 1.288 W`、`60 Hz = 1.570 W`）：
  - **H.264 1080p30**：`1.976 W`（`gpu-next`）→ `1.455 W`（`dmabuf` 无直通）→ **`1.323 W`**（ViG 直通，Adreno GPU **`85.0%` `suspended`**，较 `gpu-next` **-33.0%**）；
  - **H.264 1080p60**：`3.978 W` → `2.219 W` → **`1.679 W`**（较 `gpu-next` **-57.8%**，较 `dmabuf` 无直通 **-24.3%**）；
  - **AV1 1080p30**：`2.476 W` → `1.716 W` → **`1.645 W`**（Adreno GPU **`70.0%` `suspended`**，较 `gpu-next` **-33.6%**）；
  - **AV1 1080p60**：`4.325 W` → `2.651 W` → **`2.010 W`**（较 `gpu-next` **-53.5%**，较 `dmabuf` 无直通 **-24.2%**）；
- **边界与回归**：窗口化硬件缩放 + `30 ↔ 60 Hz` 播放中无缝切刷稳锁 `plane[70]` `NV12`（`0/0`）；4K HDR `BT.2020` 安全回落 `plane[46]` `AR30`；`s2idle` 唤醒后即刻重新命中 ViG Overlay。

## v0.6.0 实机更新（P1-b 用户态自动空闲/视频无缝降刷守护进程 `erhai-auto-dfps`）

在 P0-c（`7.4.0-rc2-p0c-vfp+` RAM-boot）+ P1-a（`erhai-input-boost` 运行中）基础上部署零依赖单二进制 C 守护进程 `erhai-auto-dfps`（`Memory: 368–536K`，1 线程，`IDLE_30HZ` 零轮询，源码归档于 `Crisping2536/ai-kb` `scripts/erhai-auto-dfps/`）：
- **原生 Wayland 低开销通道**：直接通过持久 AF_UNIX socket 驱动 KWin `kde_output_management_v2` + `org_kde_kwin_dpms_manager`，单次切刷 **2.20–10.69 ms**（均值 ~6.9 ms，零 fork），较 `kscreen-doctor` CLI（93–103 ms）快 ~15 倍；
- **静态阅读 A/B 15 s 整机功耗对照**（拔线放电 `72%`、亮度 70% / `1433`）：
  - 固定 `120 Hz`（VBLANK `8.37 ms`，`qnm_mdp avg_bw = 4.84 GB/s`）：**`3.446 W` avg**（min `2.953 W`）；
  - `erhai-auto-dfps` 自动降 `30 Hz`（VBLANK `33.34 ms`，`qnm_mdp avg_bw = 1.21 GB/s`）：**`2.397 W` avg**（min `2.016 W`）→ **`-1.048 W`（`-30.4%`）avg**、**`-0.937 W`（`-31.7%`）min**；
- **交互唤醒与视频防误降**：22 轮 `30 ↔ 120 Hz` 压测唤醒均值 **17.29 ms**（p95 `20.10 ms`）、`underrun = 0/0`、`drm_panel_disable/enable = 0/0`；全屏 60 fps `mpv` 静置 10 s 经 DRM `encoder-0 vsync`（`101%`）稳锁 `MEDIA_60HZ`（`16.67 ms / 59.97 Hz`，`underrun = 0/0`）；
- **边界与旧内核安全待命**：DPMS off/on、`tuned`（`erhai-performance` 锁 120 Hz）、Family B（90 Hz）手动让位、`pause/rollback` 全通过；重启回日常内核 `7.4.0-rc2-erhai-dev` 自动进入 `STANDBY`（`switches=0, wakeups=0`，零闪烁）。

## v0.5.0 实机更新（P0-c 同簇无缝 VFP Porch 动态切刷与零滞后带宽同步）

在 `Crisping2536/linux-sm8750` 分支 `display/erhai-seamless-vfp-dfps`（`52a94dc77bbf`，基于 P0-b2 `b66345bca74a`，18 个文件 `+422/-20`，`checkpatch --strict --no-signoff` **0 error / 0 warning / 0 check**）完成非破坏性 RAM-boot 实机验证（`7.4.0-rc2-p0c-vfp+`，零内核异常）：
- **同簇无缝切刷（零黑屏 / 零 modeset）**：Family A（`120 ↔ 60 ↔ 30 Hz`）与 Family B（`90 ↔ 50 ↔ 48 Hz`）经双链路 DSI `TIMING_DB_MODE(0x1e4)` / `REG_DSI_TOTAL.V_TOTAL` / `TIMING_FLUSH(0x1e0)` 与 DPU `INTF_VSYNC_PERIOD_F0` + `CTL_FLUSH` 同 VSYNC 原子锁存，ftrace 确认 `enc_dis/br_dis/panel_dis = 0/0/0`、`dsi_upd = 2×`、`intf_upd = 2×`；
- **零滞后 `qnm_mdp avg_bw` 同步修复**：定位并修复主线 `dpu_plane.c` 仅在 commit 阶段重算 `plane_fetch_bw` 导致的 1 帧滞后问题（在 `dpu_crtc_atomic_check()` 调 `dpu_plane_update_bw_clk()`），实测 `DRM_IOCTL_WAIT_VBLANK` 与 `qnm_mdp avg_bw` 即时严格对应（Family A `4.84 ↔ 2.42 ↔ 1.21 GB/s`，Family B `3.63 ↔ 2.02 ↔ 1.94 GB/s`）；
- **48 次高频压测与回归**：24 次静态 + 24 次全屏 `3392×2400@60` `mpv`（250 ms 间隔）全部 **`intf:1/2 underrun = 0 / 0`**；跨簇（`120 ↔ 90`、`30 ↔ 48 Hz`）安全回退完整 modeset（`0/0`），DPMS off/on 回归通过，**已具备直接推进 P1-b（自动空闲降刷）的全部条件**。

## v0.4.0 实机更新（P1-a 纯用户态输入驱动 CPU Boost 解除 `erhai-balanced` 底频锁死）

在日常内核 `7.4.0-rc2-erhai-dev-ge87020348141-af979cf31` 部署单二进制 C 守护进程 `erhai-input-boost`（`VmRSS: 1504 kB`，零轮询 `epoll`，源码归档于 `Crisping2536/ai-kb` `scripts/erhai-input-boost/`）：
- **根因定位**：`/usr/lib/tuned/profiles/erhai-balanced/tuned.conf`（`tuned`）常驻锁死 `policy0/policy6 scaling_min_freq = 1785600 / 1689600 kHz`；
- **实机 A/B 功耗对照**（拔线放电、亮度 70%/1433、120 Hz）：
  - 静态空载（Round 3）：`0.444 W` → `0.415 W`（**`-29 mW` / `-6.5%`**），Silver `1789 → 591 MHz`（`556:95.3%`）、Prime `1690 → 1018 MHz`（`1017:100.0%`）；
  - 带负载过渡（Round 1）：`3.394 W` → `3.230 W`（**`-164 mW` / `-4.8%`**）；
- **延迟与回归**：`ib-probe` 触发延迟 avg `205–305 us`（max `269–471 us`）、回落 `300 ms`（`hold 200 + tail 100 ms`）、240 Hz 合并防抖通过；`settle_ms=500` 消除 `tuned` 切换竞态；`erhai-input-boost-ctl rollback` 一键恢复原版 `erhai-balanced`。

## v0.3.0 实机更新（P0-b DPU `avg_bw`/`peak_bw` 分离与次级 1708 MHz 地板定位）

在 `Crisping2536/linux-sm8750` 分支 `display/erhai-dpu-bw-separation`（`99dc1281b2d4`，基于 P0-a `c55e0efd5068`）完成非破坏性 RAM-boot 实机验证（`7.4.0-rc2-p0b-bw+`，亮度 70%/1433，放电态，零内核异常）：
- **6 档静态（`120/90/60/50/48/30 Hz`）+ 3 档动态 8 s 全屏 `mpv` 压测（`60/48/30 Hz`）全部 `intf:1/2 underrun = 0 / 0`**；
- **`qnm_mdp` `avg_bw` 随刷新率严格线性下降**（`4.84 → 3.63 → 2.42 → 2.02 → 1.94 → 1.21 GB/s`，`30 Hz` 降幅 `-79.8%`），`peak_bw` 保护在 `2.60 GB/s`（Family A）/ `1.82 GB/s`（Family B），整机静态放电功耗在 `120/90/60/30 Hz` 降 **`12%–35%`**（`30 Hz` 最低 `0.087 W`）；
- **隔离定位次级 `1708 MHz` DDR 地板**：息屏 `kscreen-doctor --dpms off` 后 DPU 挂起且 `qnm_mdp = 0/0`，DDR 仍为 `1708 MHz (75.9%)`，`547/1353/1555 MHz` 全程 `0 ticks`；拔线后 `a600000.usb`（`dwc3-qcom`，`udc=not attached`）仍无法 runtime suspend（常驻 `avg=1M / peak=2.5M kBps` 与 `gcc_usb30_prim_gdsc=256`），而 `1c00000.pcie`（WCN7850）已正常开启 `ASPM L0s/L1 + L1.1/L1.2`。

## v0.2.0 实机更新（P0-a RAM-boot 遥测基线）

在 `Crisping2536/linux-sm8750` 分支 `display/erhai-xn242-dfps-7modes`（`c55e0efd5068`）完成非破坏性 RAM-boot 实机验证（亮度 70%/1433，放电态）：
- **6 档（`120/90/60/50/48/30 Hz`）全部 `0 underrun` 点亮**，整机最低放电功耗由 `0.906 W`（120 Hz）降至 `0.169 W`（30 Hz）；
- **100% 实机证实 `dpu_plane.c:140` `vtotal*fps` 缺陷**：Family A（`120/60/30 Hz`）`qnm_mdp` `avg_bw` 全锁死 **`5,977,055 kBps`**，Family B（`90/50/48 Hz`）为 **`4,182,589 kBps`**（-30.02%），但全 6 档 DDR 仍钉在 **`1708 MHz`**（占比 `68.6%–98.8%`）→ 直接驱动 **P0-b**（分离 `avg_bw` / `peak_bw`）；
- **144 Hz 裁剪根因**：Android 采用 **4-LM Quad-Pipe**（120/144 Hz 落入 `337 MHz` SVS，上限 `660 MHz` TURBO），Linux 主线 2-LM 下 144 Hz 需 `~635.96 MHz > 575 MHz`（`NOM_L1`）被 `dpu_crtc_mode_valid` 裁为 `MODE_CLOCK_HIGH`。

## 模型结构

| 文件 | Package | 系统工程视图与内容 |
| :--- | :--- | :--- |
| `model/01_context_opscon.sysml` | `LinuxDisplayPowerContext` | 系统上下文边界（SoI vs 外部环境）、利益相关者与 4 类实测运行场景 |
| `model/02_requirements.sysml` | `LinuxDisplayPowerRequirements` | 与 Android 1:1 对齐的 R1–R5 及四层子系统需求、P0-a 实测基线与差距标注 |
| `model/03_architecture_icd.sysml` | `LinuxDisplayPowerArchitecture` | 与 Android 同构的四层架构（含 2-LM vs 4-LM 与 `vtotal*fps` 缺陷属性）、5 组共轭端口与 `satisfy` 矩阵 |
| `model/04_behavior_power_flows.sysml` | `LinuxDisplayPowerBehavior` | 当前主线显示功耗状态机与 4 条实测动作流 |
| `model/05_comparison_porting_map.sysml` | `LinuxAndroidSimilarityAndPortingMap` | P0-a 6 档实机遥测模型、四层相似度评分矩阵与原子化 `P0-a/b/c/opt` + `P1–P3` 移植路线图 |

## 验证与查看

```bash
spec42 check model --warnings-as-errors
```

## Daily Kernel Promotion (2026-12-27)

- **Branch**: `Crisping2536/linux-sm8750` `erhai-daily-20261228` @ `eb89148a32ec` (based on `main` @ `e87020348141`, 18 unique commits across all 10 Open PRs `#25/#27/#29/#30/#31/#32/#33/#34/#35/#36` — including P0-a/P0-b/P0-b2/P0-c display power stack, P2-a1 DPU `COLOR_ENCODING`/`COLOR_RANGE`, `erhai-sktune-phase2`, `erhai-thermal-ntc`, `input/pogo-kb-btn-release`, and `iris-preserve-error-timestamp`; excluding the 4 in-progress charging branches).
- **Daily Deployment**: Built on `pc1` WSL2 (`7.4.0-rc2-erhai-daily-261228+`, `CONFIG_DEBUG_INFO_BTF=y` + `CONFIG_DEBUG_INFO_BTF_MODULES=y`), promoted via `/boot/erhai -> erhai.a` (instant rollback to `20261227` via `/boot/erhai.b`; stock backup `/boot/erhai.stock.bak`), with `erhai-auto-dfps` updated to detect PR `#34` `dpu_encoder_seamless_vfp_update` and `a600000.usb` `power/control=auto` persisted via `/etc/udev/rules.d/90-erhai-usb-autosuspend.rules`.
- **Cold-Boot Verification**: `BTF: -22` = `0`, kernel faults = `0`, `interconnect-1/state_synced = 1`, `erhai-auto-dfps` (`active`, `kernel_p0c=1`, `IDLE_30HZ` `qnm_mdp avg_bw = 1,210,023 kB/s`, `underrun = 0/0`) and `erhai-input-boost` (`active`, `384000 / 1017600`) both live on daily boot, `--dpms off` `disp_cc_mdss_mdp_clk enable_count = 0`, and `a600000.usb` `runtime_status = suspended` when unplugged.
