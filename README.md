<h1 align="center">ASTLIBRA Remake</h1>

<p align="center">ASTLIBRA 重制项目仓库，用于管理项目源码、美术与音频素材及开发文档。</p>

![ASTLIBRA Remake 主视觉](assets/images/astlibra-banner.jpg)

## 目录结构

```text
.
├── project.godot    # Godot 4.8 工程入口（主场景：res://src/scenes/cave_greybox.tscn）
├── export_presets.cfg # Windows / Linux 导出预设模板
├── art_src/         # 可编辑美术源文件（.blend 等，已通过 .gdignore 排除 Godot 自动导入）
├── assets/          # 引擎导入素材（.glb 模型、图片、音频、字体）
│   ├── audio/       # 音频素材
│   ├── fonts/       # 字体文件
│   ├── images/      # 图片与界面素材
│   └── models/      # Blender 导出的 glTF 2.0 (.glb) 资产
├── docs/            # 设计文档、采集规范与角色交接记录（已排除 Godot 导入）
├── src/             # GDScript 源代码与场景（斜 45° 确定性仿真与 3D 表现层严格分离）
│   ├── core/        # 临时调试参数（DEBUG_ 前缀）与斜 45° 坐标/朝向换算
│   ├── world/       # 纯三维可走场地、阶梯高台与地面高度采样（PlayableArena3D）
│   ├── actors/      # 八方向玩家状态机（柔和锁敌、140° 格挡、连击与换装）与含破防循环的调试标靶
│   ├── combat/      # 三维战斗类型与柱状扇区/弹体/破防结算（CombatResolver）
│   ├── simulation/  # 确定性遭遇仿真、JSON 回放读写与 SHA-256 摘要（EncounterSimulation）
│   ├── presentation/# 斜 45° 相机、独立组装场景 HeroAssembly3D、NPR 卡通描边着色器与洞窟 3D 表现
│   ├── ui/          # 独立二维 HUD（资源条、相机投影敌方血条/破防条与浮动提示）
│   └── scenes/      # Godot 场景（cave_greybox.tscn，支持 --replay-verify 与 --capture-dir CLI）
├── tests/           # Godot 4.8 无头自动化回归测试（run_tests.gd、check_reimport_probe.gd）
└── tools/           # Blender 资产导出脚本、重导入验证与 Windows/Linux 双平台导出对账脚本
```

## 快速运行与验证

- **打开工程**：使用 **Godot 4.8（`4.8.stable`）** 导入仓库根目录的 `project.godot`，直接运行主场景 `res://src/scenes/cave_greybox.tscn`。
  - 操作按键：`W/A/S/D` 或方向键屏幕对齐八方向移动、`Space/K` 跳跃、`J/Z` 挥剑（柔和锁敌）、`L/X/Shift` 140° 举盾格挡、`U/Q/C` 远程技能、`E/F7` 热切换剑盾模型、`R` 重置、`F2` 碰撞体与扇区叠加、`F3` 特效开关、`F4` 简模 / NPR `.glb` 骨骼组装切换、`F5` 基础回放、`F8` 破防追击+换装回放、`F6` 切换 45° 正交 / 32° 窄透视镜头。
- **重建调试角色与剑盾 `.glb`（Blender 5.3.1）**：
  ```powershell
  blender --background --python tools/blender/build_debug_hero_glb.py
  blender --background --python tools/blender/build_debug_equipment_glb.py
  ```
- **运行自动化回归测试与重导入验证（Godot 4.8 无头模式）**：
  ```powershell
  godot --headless --path . --import
  godot --headless --path . --script res://tests/run_tests.gd
  .\tools\verify_reimport.ps1
  ```
- **导出 Windows / Linux 原生构建并核对双平台回放一致性**：
  ```powershell
  .\tools\export_and_verify.ps1 -CaptureScreenshots
  ```

## 开发状态

已完成**方案 A（斜 45° 立体 2.5D ARPG）**的 M1 工程底座与 M2 前段技术管线闭环：确定性三维仿真核心（八方向移动、阶梯高台、140° 格挡、近战攒 ST → 破防增伤 → 自然恢复、热换装与 JSON/SHA-256 回放）、Blender 5.3.1 角色白模（含双白带辅助骨）与独立剑盾 `.glb` 导出、独立引擎组装场景 `HeroAssembly3D` + NPR 卡通描边着色器、0 手工修复重导入回归、Windows（NVIDIA T1000 Vulkan Forward+）与 WSL2 Linux 原生构建双平台回放逐字节一致验收。所有未核实数值仍严格隔离于 `src/core/debug_tuning.gd`（`DEBUG_` 前缀），下一阶段核心阻塞项为 **M0 官方 Steam Revision 实机流程与参考帧采集**。

## 贡献

欢迎提交 Issue 或 Pull Request。
