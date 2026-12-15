# 碎叶城 · 两城之间　Suyab

**一段可以走回头路的丝路街市，一场可以反复练习的守门人决斗。**

[运行游戏](#运行游戏) · [57 份 Blender 工程](blender/) · [开发路径](#开发路径) · [动手改一处](#动手改一处) · [自动测试](#自动测试) · [考据与署名](CREDITS.md) · [素材许可](ASSETS.md)

![行者走过井市，驮队停在通往镇城的折门前](docs/images/market.png)

最初我只想做一场 Boss 战。等院子搭好，又想知道戴斗笠的行者在推门之前会遇到谁。于是，院门外有了一整条街。

从旧市口出发，沿着驼铃找井市，拐进粟特商宅看看织工，再穿过两道错开的城门，到大云寺看看瓦工手边的红瓦。走到花石庭前，先停下脚步，再看自己的影子。此时可以进门挑战，也可以回客舍，听那位旅人说一句「灯借我多点一会儿，同行的人还没到。」

这是基于 **2.0.0** 的完整可玩 Godot 工程，中文界面，离线单人。**代码采用 [MIT](LICENSE)，原创游戏素材仅限随本项目学习、运行和非商业展示。** 请先阅读[素材使用范围](ASSETS.md)。

| 街区 | 人物与物件 | 游戏资源 |
| --- | --- | --- |
| 主路约 150 米，绕两院约 243 米 | 15 位居民与旅人、3 只牲畜 | 57 份 GLB、6 张贴图、35 份声音 |
| 约 2,909 平方米可达地面 | 45 句短话、17 处可选注记 | 184 个网格，合计约 349 万个三角面 |
| 27 组建筑体量、4 处室内 | 54 类陈设，1 场 Boss 战 | 两首原创配乐《暮过双城》《十二门风起》 |

面积只计游戏内可走到的地面。三角面数为模型合计，实际绘制量随镜头变化。

## 运行游戏

1. 安装 [Godot 4.8 标准版](https://godotengine.org/download/)，使用 Forward+。无需 .NET、Blender、Python、Git LFS 或 AI 服务即可试玩。
2. 点本页 **Code → Download ZIP** 后完整解压，或在 **Code** 菜单复制仓库地址，用 Git 克隆。模型、贴图和音频已放在仓库里。
3. 在 Godot 项目管理器中选择 **导入**，打开 [game/project.godot](game/project.godot)。等待首次资源导入结束，按 **F5** 运行主场景。
4. 按回车选择「入城漫游」。想直接练习可以选「直抵花石庭」或「单招练习」。

如果已将 Godot 命令加入 PATH，在仓库根目录也可以运行以下命令。

```sh
godot --headless --path game --import
godot --path game
```

在 macOS 的 Metal 环境完成验证，Windows、Linux 和实体手柄尚未实测。中文出现方框时，请先安装或启用中文字体，例如 Noto Sans CJK SC 与 Noto Serif CJK SC。默认窗口 1280 × 720，按 V 可切换清晰／流畅。仅导出应用时才需要匹配的导出模板。仓库带有 macOS 预设，导出前请创建本地 `build/` 目录并设置自己的应用标识。

| 场景 | 键鼠操作 |
| --- | --- |
| 街巷 | WASD 移动，Shift 慢步，鼠标环顾，右键细看，滚轮调距离 |
| 舆图与探索 | Tab 开合地图，T 切换路线，E 读注记或确认入庭，H 显隐提示 |
| 花石庭 | J／左键出招，空格／K／右键翻滚，Q／Tab／中键切换锁定，R 重来 |
| 回放 | 结算时选「复看本局」，空格切换半速，P 暂停，右方向键单步 |
| 通用 | Esc／P 暂停，V 切画质，F 全屏，M 静音。庭内暂停或结算可重返街巷 |

## 打开 Blender 工程

[模型目录](blender/)收录 2.0.0 的 **57 份可编辑工程**，与游戏中的 57 份 GLB 一一对应。用 Blender 5.3.1 打开单个 `.blend` 就能查看模型，不用先启动游戏。试玩只依赖 Godot。

| 想看什么 | 从这里打开 |
| --- | --- |
| 行者的斗笠、披肩与袍摆怎样跟随身体 | [行者 · 45 根骨骼](blender/keeper/traveller.blend) |
| 两道城门如何错开，遮住街巷的尽头 | [折门 · 34 个网格](blender/quarter/fold.blend) |
| 唐式梁架与西域商宅如何并置 | [大云寺](blender/quarter/dayun.blend) · [商宅](blender/quarter/compound.blend) |

工程按场景和角色拆分。街区拼装、灯光和实时动作由 Godot 完成。工程里的模型与绑定适用[原创素材许可](ASSETS.md)，仅限随本项目学习、运行和非商业展示。

## 开发路径

整个项目先做可反复挑战的封闭庭院，再从庭门向外扩展。下面按实际开发顺序列出每轮要解决的问题，链接均指向当前实现。仓库从可玩成品建立独立历史，早期原型的取舍记录在这里。

### 01　先把素材送进引擎

用 **Astra 6.3** 辅助设计讨论、编写脚本与测试，用 **Python** 生成几何、服饰纹样、声景和配乐，用 **Blender 5.3.1** 检查米制尺寸、骨架和权重，最后由 **Godot 4.8 + GDScript** 驱动实时场景。运行时没有大模型请求。

早期做了独立的资产工作台管理原件、版本、来源与审核。这里直接提供已经核准的游戏输入，读者无需搭建工作台。首章的 [41 项输入](game/preview.json)和街区的 [57 项输入](game/quarter/assets.json)分别记录文件名、版本和 SHA-256。先定下这一点，后来改动街区天光时就能单独确认庭内资源是否变化。

### 02　做出一场能靠观察打熟的战斗

先用简单轮廓验证起手、命中和收招是否看得清，再加入精力、朝向、锁定和翻滚。战斗逻辑固定每秒 60 步。行者只有普通攻击和翻滚两种主要动作。守门人的「封门、横风、回铃、踏沙」各有自己的节奏。单招练习和完整对战共用同一套逻辑。

从 [court.gd](game/court.gd) 找输入入口，看 [bout.gd](game/combat/bout.gd) 如何推进一局，再对照 [行者](game/combat/pilgrim.gd)、[守门人](game/combat/keeper.gd)和[镜头](game/combat/view.gd)。[record.gd](game/combat/record.gd)记下游戏指令的变化和事件，复看时重新驱动这套逻辑。

![花石庭内，行者面对守门人](docs/images/keeper.png)

### 03　动作、光影和声音各自调校

动作初版显得僵硬。保留已经定下的判定时刻，改进[骨架姿态与过渡](game/actor/body.gd)、[步态和落脚](game/actor/stride.gd)。庭内继续使用[水墨材质](game/stage/paint.gd)和[远景层次](game/stage/distance.gdshader)。配乐经历了一轮重写，最终将《十二门风起》拆成可同步播放的层，在[战斗混音](game/sound/court_mix.gd)中给动作提示留出空间。至此完成首章《守门人》。

### 04　让城门两边有不同的生活

以七世纪末的碎叶为创作背景。先用[平面与动线数据](game/quarter/survey.json)走通旧市、折门和寺院，再借助 [lanes.gd](game/quarter/lanes.gd)处理碰撞和镜头遮挡。客舍的十字坠、商宅的娜娜女神彩绘和大云寺的红瓦来自不同层级的历史线索。有关年代差异和创作推演，见[考据笔记](CREDITS.md)。

| 商宅彩绘厅 | 镇城东街 |
| --- | --- |
| ![商宅中的织工与家宅彩绘](docs/images/painting.png) | ![穿过折门后的朱柱、灰瓦与雪山](docs/images/street.png) |

居民只需在合适的时机说一句话。为每人安排[日程与短句](game/quarter/day.gd)，结合[让路和行走](game/quarter/wander.gd)、[身体反应](game/quarter/pose.gd)、[人物管理](game/quarter/locals.gd)和[街道声场](game/quarter/market.gd)，让玩家可以停下来观察，也可以一直走过去。

### 05　把两套玩法接在同一扇门上

[entry.gd](game/entry.gd)管理街巷和庭院之间的切换。进入庭院前先准备对战场景，过门时交接输入、画面和声音。返回后，街巷里的行者还在来处。用[连续穿行测试](game/quarter/crossing.gd)从市口走到庭门，检查战斗、暂停、落败和重返街巷。

初版街区雾感太重，脚步盖过市声。最后为街区单独设计[黄昏天光](game/quarter/daylight.gd)和[材质受光](game/quarter/surface.gdshader)，保留庭前的[离影效果](game/quarter/veil.gdshader)。脚步按步速减轻约 8 至 12 dB，室内再降低约 2.5 dB。

![花石庭前的缺瓣铺石和离影](docs/images/above.png)

## 动手改一处

| 想试的改动 | 打开哪里 | 如何观察 |
| --- | --- | --- |
| 给果商换一句招呼 | [day.gd](game/quarter/day.gd) 的 `LINES`，搜索 `fruiter` | 保留角色名和三句结构，从旧市口走近果摊 |
| 让室内脚步再轻一些 | [market.gd](game/quarter/market.gd) 的 `landing()` | 比较客舍门内外同一速度的落脚声 |
| 改变庭内节奏 | [keeper.gd](game/combat/keeper.gd) 的 `TIMING` 和 `RECOVER` | 先试单招练习，再检查固定回放从哪一步开始变化 |
| 调整街景与庭前的反差 | [daylight.gd](game/quarter/daylight.gd)、[afterglow.gdshader](game/quarter/afterglow.gdshader) | 从镇城东街走向花石庭，再原路折返 |

## 自动测试

可选。使用 Python 3.9+ 标准库，在仓库根目录运行。把命令中的 `godot` 换成本机 Godot 4.8 可执行文件的名称或路径。

```sh
# 只核对资源
python3 tools/check.py

# 导入后检查移动、相遇、连续穿行和一局回放
python3 tools/check.py --godot godot

# 运行全部 11 组街区测试和 6 组战斗回放
python3 tools/check.py --godot godot --full
```

不用 Python 也能在首次导入后单独运行一组。

```sh
godot --headless --path game --fixed-fps 60 --quit-after 14000 -- walk-test routes
godot --headless --path game --quit-after 90 -- duel-test check learning
```

街区检查可查看 [test.gd](game/quarter/test.gd)。[回放校验](game/proof.gd)只读取[六组内置测试数据](game/tests/)，对比事件、结果与操作状态。资源哈希和战斗回放对应本版基线。主动改动模型、音频或判定参数后，相应测试可能报告差异。

## 公开版范围与隐私

- 提供能直接启动的游戏、运行所需资源、着色器、固定输入、测试工具和 57 份经过隐私清理的 Blender 编辑源件。独立资产工作台、离线生产脚本、内部验收文件和应用构建不在本仓库。
- 游戏无需登录或联网。正常结算在 Godot 的 `user://last-bout.json` 保存上一局的游戏指令与战斗事件，下一局结算时替换。退出不保留漫游位置。公开版使用独立的 `Suyab-Community` 数据目录。
- 公开版移除了内部摄影、设备性能报告和任意路径的回放导入入口。请勿在 Issue 中粘贴完整本机日志、账户信息、私人路径或凭据。
- 欢迎提交代码改进。复用代码时保留 [MIT 声明](LICENSE)。原创素材可随本项目学习、运行和非商业展示，独立再利用或商用需另行授权，详见 [ASSETS.md](ASSETS.md)。
