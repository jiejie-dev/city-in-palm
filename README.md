# 方寸天地 / City-in-Palm

一款3D写实风格的城市建造与经营类游戏。

## 游戏简介

在方寸天地中，你将从一片空白的土地开始，建造属于自己的城市。管理资源、发展生产链、与其他玩家进行交易，打造繁荣的都市。

## 核心特色

- **网格建造**: 正方形网格系统，自由规划城市布局
- **资源管理**: 基础资源、加工资源、稀有资源的完整体系
- **生产链**: 从原材料到成品的完整产业链
- **交易系统**: 城市内部自动交易 + 玩家间交易市场 + 全局交易所
- **任务剧情**: 丰富的主线与支线任务，推动城市发展
- **异步多人**: 与其他玩家进行交易互动

## 技术栈

- **引擎**: Godot 4.x (GDScript)
- **平台**: iOS / Android / Windows / macOS / Linux
- **目标商店**: Steam / App Store

## 文档目录

详细的游戏设计文档位于 `docs/` 目录：

1. [游戏概述](docs/01-game-overview.md)
2. [核心系统设计](docs/02-core-systems.md)
3. [经济与交易系统](docs/03-economy-trading.md)
4. [建筑与科技树](docs/04-buildings-tech.md)
5. [任务与剧情系统](docs/05-quests-narrative.md)
6. [多人与社交系统](docs/06-multiplayer-social.md)
7. [UI/UX设计](docs/07-ui-ux.md)
8. [技术架构](docs/08-technical-architecture.md)
9. [美术风格指南](docs/09-art-style-guide.md)
10. [开发路线图](docs/10-roadmap.md)

## 项目结构

```
city-in-palm/
├── project.godot              # Godot项目配置
├── scripts/                   # GDScript脚本
│   ├── core/                  # 核心系统
│   ├── grid/                  # 网格系统
│   ├── building/              # 建筑系统
│   ├── economy/               # 经济系统
│   ├── production/            # 生产链系统
│   └── utils/                 # 工具类
├── scenes/                    # 场景文件
├── resources/                 # 资源配置
├── models/                    # 3D模型
├── textures/                  # 纹理
├── audio/                     # 音频
└── docs/                      # 设计文档
```

## 开发状态

当前阶段：Phase 1 - 核心玩法原型开发中
