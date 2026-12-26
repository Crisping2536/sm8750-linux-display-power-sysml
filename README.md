# SM8750 Linux Display Power Management (SysML v2 / Spec42)

基于 **INCOSE Systems Engineering Handbook 5th Edition / ISO/IEC/IEEE 15288** 方法论，使用 **SysML v2 (`spec42`)** 对 OnePlus Pad 2 Pro（`OPD2413`，高通 `SM8750`）**Ubuntu 26.04 LTS ARM64（主线内核 `7.4.0-rc2-erhai-dev` + `drm/msm` DPU 12.0 + KWin Wayland + `erhai-*` 守护进程）** 的显示电源管理系统进行实测建模。

本仓库与 Android 侧参考模型 **[`Crisping2536/sm8750-display-power-sysml`](https://github.com/Crisping2536/sm8750-display-power-sysml)** 保持严格 **1:1 四层同构、共轭端口契约与需求编号对齐**，用于直接对比 Linux 主线与 Android SDE 显示电源系统的架构相似度、能力差距与 P0–P3 移植路线图。

## 模型结构

| 文件 | Package | 系统工程视图与内容 |
| :--- | :--- | :--- |
| `model/01_context_opscon.sysml` | `LinuxDisplayPowerContext` | 系统上下文边界（SoI vs 外部环境）、利益相关者与 4 类实测运行场景 |
| `model/02_requirements.sysml` | `LinuxDisplayPowerRequirements` | 与 Android 1:1 对齐的 R1–R5 及四层子系统需求、当前实测基线与差距标注 |
| `model/03_architecture_icd.sysml` | `LinuxDisplayPowerArchitecture` | 与 Android 同构的四层架构、5 组共轭端口（ICD）互联拓扑与 `satisfy` 分配矩阵 |
| `model/04_behavior_power_flows.sysml` | `LinuxDisplayPowerBehavior` | 当前主线显示功耗状态机（含不可达的低刷/温控降刷态）与 4 条实测动作流 |
| `model/05_comparison_porting_map.sysml` | `LinuxAndroidSimilarityAndPortingMap` | Android vs Linux 四层相似度评分矩阵与 P0–P3 移植工作包定义 |

## 验证与查看

```bash
spec42 check model --warnings-as-errors
spec42 diagram list model
```
