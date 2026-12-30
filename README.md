# 摇曳的迷宫 · 回返信标

WorldFlip DLC1 · v0.2.4 · Godot 4.6.3

从基地车的夜班工作台出发，带领干员探索五层迷宫。用弹板控制地面小队的球路，在高台部署干员，守住中继。当前版本包含 473 张干员卡、十区 50 张战场和 84 项远征作战。

## 开始试玩

用 Godot 4.6.3 导入 [game/project.godot](game/project.godot)，资源导入完成后按 F5。Windows 也可以双击 [开始试玩.cmd](开始试玩.cmd)。脚本会查找 `WF_GODOT` 指定的程序、本机原有的引擎目录或 PATH 中的 `godot`。

```sh
godot --headless --path game --import
godot --path game
```

游戏运行所需资源已放在 `game/`。可以独立运行，无需下载主作或重新生成角色。首次导入需要一些时间。

[操作与玩法](docs/试玩说明.md) · [十区机关](docs/战场机制.md) · [50 张布局](docs/五十张布局.md) · [版本计划](docs/版本计划.md)

## 开发目录

| 目录 | 放什么 | 从哪里开始 |
| --- | --- | --- |
| [game](game/) | Godot 工程、脚本、场景和运行资源 | [主场景](game/main.tscn) · [页面与流程](game/main.gd) · [战斗](game/battle/) |
| [content](content/) | 可编辑角色原稿、设计表与藏品来源 | [角色设计](content/角色设计/) · [角色素材](content/角色素材/) · [藏品](content/藏品/) |
| [tools](tools/) | 素材同步、资源校验、打包和归档脚本 | [干员工具](tools/actors/) · [打包校验](tools/asset_smoke.gd) · [Android 构建](tools/build_android.ps1) |
| [docs](docs/) | 试玩说明、设计和开发指引 | [开发与构建](docs/开发与构建.md) · [素材来源](docs/素材来源.md) · [战役规划](docs/战役规划.md) |

`build/` 存放本机导出和快照，`local/` 存放测试、录屏、工作底稿与旧版资料。两者均已忽略，克隆后无需补齐。发布前请查阅 [开发准则](AGENTS.md)。

本项目为同人作品。角色、原作素材、第三方数据和字体的来源见[素材说明](docs/素材来源.md)。本仓库未为这些内容另行授予使用许可。
