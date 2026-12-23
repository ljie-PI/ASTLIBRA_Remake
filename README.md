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
│   ├── actors/      # 八方向玩家状态机（柔和锁敌、140° 格挡）与 M1 调试标靶
│   ├── combat/      # 三维战斗类型与柱状扇区/弹体结算（CombatResolver）
│   ├── simulation/  # 确定性遭遇仿真与可重复回放（EncounterSimulation）
│   ├── presentation/# 斜 45° 相机（CameraRig）与只读洞窟 3D 表现（Presentation3D）
│   ├── ui/          # 独立二维调试 HUD（DebugHud）
│   └── scenes/      # Godot 场景（cave_greybox.tscn）
├── tests/           # Godot 4.8 无头自动化回归测试（tests/run_tests.gd）
└── tools/           # 资产导出与辅助脚本（含 Blender .glb 构建脚本）
```

## 快速运行与验证

- **打开工程**：使用 **Godot 4.8（`4.8.stable`）** 导入仓库根目录的 `project.godot`，直接运行主场景 `res://src/scenes/cave_greybox.tscn`。
  - 操作按键：`W/A/S/D` 或方向键屏幕对齐八方向移动、`Space/K` 跳跃、`J/Z` 挥剑（柔和锁敌）、`L/X/Shift` 140° 举盾格挡、`U/Q/C` 远程技能、`R` 重置、`F2` 碰撞体叠加、`F3` 特效开关、`F4` 简模 / `.glb` 骨骼模型切换、`F5` 播放确定性回放、`F6` 切换 45° 正交 / 32° 窄透视镜头。
- **重建调试白模 `.glb`（Blender 5.3.1）**：
  ```powershell
  blender --background --python tools/blender/build_debug_hero_glb.py
  ```
- **运行自动化回归测试（Godot 4.8 无头模式）**：
  ```powershell
  godot --headless --path . --import
  godot --headless --path . --script res://tests/run_tests.gd
  ```

## 开发状态

已切换并重构为**方案 A（斜 45° 立体 2.5D ARPG）**：完成 M1 工程骨架、三维确定性仿真核心（XZ 八方向移动 + Y 阶梯高台）、北高南低洞窟祭坛灰盒场景、Blender 5.3.1 → Godot 4.8 `.glb` 管线验证及主角/嘉隆首轮角色建档；当前灰盒参数统一隔离在 `src/core/debug_tuning.gd`（`DEBUG_` 前缀），待 M0 实机参考与正式美术资产接入后迭代替换。

## 贡献

欢迎提交 Issue 或 Pull Request。
