# 碎叶城 · 两城之间｜Blender 模型目录

[返回游戏](../README.md) · [花石庭与战斗](#花石庭与战斗) · [街巷与建筑](#街巷与建筑) · [居民与牲畜](#居民与牲畜) · [素材许可](../ASSETS.md)

2.0.0 版共有 **57 份可编辑工程、184 个网格、3,489,089 个三角面**。文件按游戏部件拆分，每份都可以独立打开。目录中的 GLB 链接指向 Godot 实际读取的配套模型。原始造型使用 Blender 脚本或程序化建模制作，街区的编辑工程由对应 GLB 导入后保存。

**这些工程按[原创素材许可](../ASSETS.md)提供，仅限随本项目学习、运行和非商业展示。** 仓库的 MIT 许可适用于代码与技术文档。

## 先看哪一份

1. **看城门**　打开 [fold.blend](quarter/fold.blend)，在大纲视图中逐个隐藏物体，观察两道折门之间的通道。想看行人在其中如何通行，可对照[街区布局数据](../game/quarter/survey.json)。
2. **看角色**　打开 [traveller.blend](keeper/traveller.blend)，从大纲视图选择骨架，切到姿态模式。选中一根手臂骨骼，轻微旋转，观察衣袖随蒙皮变形。按 `Alt + R` 清除所选骨骼的姿态旋转。若看不见骨架，先开启视图叠加。
3. **看街市**　从 [西市土屋](quarter/oldtown.blend)、[织棚](quarter/marketcloth.blend)和[果商](quarter/fruiter.blend)入手。要看完整街景，请运行游戏。[scene.gd](../game/quarter/scene.gd)加载 25 组街景模型，[locals.gd](../game/quarter/locals.gd)管理居民与牲畜。

## 打开与修改

- 用 **Blender 5.3.1** 验证。点击下表的工程名，选择 **Download raw file** 下载，或直接打开克隆目录内的文件。工程不需要外链资源或自动运行脚本。视图中找不到物体时，按 `Home` 让所有可见物体进入视野。
- 20 份工程带有骨架和蒙皮。行者和守门人各有 45 根骨骼，15 位居民各 26 根，3 只牲畜各 22 根。这些文件没有预烘焙的动作片段。动作可从[战斗角色](../game/actor/body.gd)、[步态](../game/actor/stride.gd)和[街头姿态](../game/quarter/pose.gd)追到实时驱动代码。
- 街区在实体着色下可用顶点色查看底色。游戏的[光照与材质](../game/quarter/surface.gdshader)还会读取顶点色和 UV 数据。改模型时请保留这些属性，以及对象名、骨骼名、原点和比例。
- 建议先另存副本。编辑 `.blend` 不会直接改变游戏。要在本地试验，可将修改后的模型导出为 GLB，在单独的测试副本中替换表中对应文件，等 Godot 重新导入。修改后原版哈希检查会报告差异。两份 `vine.blend` 分属庭院和街区，路径有别。
- 文件按签发清单逐项核对，移除了保存对话框里的本机目录，渲染输出设为相对路径。逐份回读检查网格、面数、骨骼与权重。下载后可按 [SHA256SUMS](SHA256SUMS) 复核，在本目录运行 `shasum -a 256 -c SHA256SUMS` 或 `sha256sum -c SHA256SUMS`。

## 花石庭与战斗

| 名称 | Blender 工程 | 游戏模型 | 网格 | 三角面 | 骨骼 |
|---|---|---|---:|---:|---:|
| 行者 · 风里客 | [traveller.blend](keeper/traveller.blend) | [GLB](../game/inputs/traveller.glb) | 1 | 100,682 | 45 |
| 守门人 · 引路客 | [keeper.blend](keeper/keeper.blend) | [GLB](../game/inputs/keeper.glb) | 1 | 172,652 | 45 |
| 逆风神影 · 浮雕 | [apparition.blend](keeper/apparition.blend) | [GLB](../game/inputs/apparition.glb) | 2 | 29,634 | — |
| 花石庭 · 高台 | [court.blend](keeper/court.blend) | [GLB](../game/inputs/court.glb) | 4 | 85,660 | — |
| 唐镇 · 重门 | [station.blend](keeper/station.blend) | [GLB](../game/inputs/station.glb) | 3 | 79,242 | — |
| 商道 · 焦廊与客舍 | [alley.blend](keeper/alley.blend) | [GLB](../game/inputs/alley.glb) | 3 | 24,018 | — |
| 双城 · 远楼与街巷 | [town.blend](keeper/town.blend) | [GLB](../game/inputs/town.glb) | 3 | 79,838 | — |
| 双城 · 台下商街 | [district.blend](keeper/district.blend) | [GLB](../game/inputs/district.glb) | 4 | 52,084 | — |
| 楚河谷 · 层山 | [plateau.blend](keeper/plateau.blend) | [GLB](../game/inputs/plateau.glb) | 4 | 52,800 | — |
| 枯藤 · 寒秋 | [vine.blend](keeper/vine.blend) | [GLB](../game/inputs/vine.glb) | 1 | 33,826 | — |
| 商货 · 旧车与陶器 | [cargo.blend](keeper/cargo.blend) | [GLB](../game/inputs/cargo.glb) | 2 | 40,307 | — |
| 唐镇 · 灯楼 | [beacon.blend](keeper/beacon.blend) | [GLB](../game/inputs/beacon.glb) | 1 | 68,378 | — |
| 织市 · 拱廊商厅 | [bazaar.blend](keeper/bazaar.blend) | [GLB](../game/inputs/bazaar.glb) | 1 | 37,295 | — |
| 风铃 · 织架 | [chimes.blend](keeper/chimes.blend) | [GLB](../game/inputs/chimes.glb) | 2 | 13,810 | — |

## 街巷与建筑

| 名称 | Blender 工程 | 游戏模型 | 网格 | 三角面 | 骨骼 |
|---|---|---|---:|---:|---:|
| 西市 · 平顶土屋 | [oldtown.blend](quarter/oldtown.blend) | [GLB](../game/quarter/art/oldtown.glb) | 15 | 175,674 | — |
| 镇城 · 瓦舍与朱柱 | [newtown.blend](quarter/newtown.blend) | [GLB](../game/quarter/art/newtown.glb) | 12 | 349,472 | — |
| 十二门 · 两重折关 | [fold.blend](quarter/fold.blend) | [GLB](../game/quarter/art/fold.glb) | 34 | 526,628 | — |
| 旧市 · 织棚四座 | [marketcloth.blend](quarter/marketcloth.blend) | [GLB](../game/quarter/art/marketcloth.glb) | 4 | 9,328 | — |
| 缺瓣 · 两城的路 | [paths.blend](quarter/paths.blend) | [GLB](../game/quarter/art/paths.glb) | 13 | 141,238 | — |
| 楚河谷 · 双层远山 | [hills.blend](quarter/hills.blend) | [GLB](../game/quarter/art/hills.glb) | 2 | 67,072 | — |
| 墙外 · 望楼与层檐 | [horizon.blend](quarter/horizon.blend) | [GLB](../game/quarter/art/horizon.glb) | 19 | 148,022 | — |
| 大云寺 · 梁架与廊 | [dayun.blend](quarter/dayun.blend) | [GLB](../game/quarter/art/dayun.glb) | 1 | 121,584 | — |
| 殿灯 · 莲座与彩塑 | [votive.blend](quarter/votive.blend) | [GLB](../game/quarter/art/votive.glb) | 1 | 97,135 | — |
| 商宅 · 日月与狮 | [compound.blend](quarter/compound.blend) | [GLB](../game/quarter/art/compound.glb) | 1 | 30,853 | — |
| 客舍 · 借宿的灯 | [inn.blend](quarter/inn.blend) | [GLB](../game/quarter/art/inn.glb) | 1 | 23,865 | — |
| 折门 · 值房 | [office.blend](quarter/office.blend) | [GLB](../game/quarter/art/office.glb) | 1 | 67,912 | — |
| 果筐与谷担 | [food.blend](quarter/food.blend) | [GLB](../game/quarter/art/food.glb) | 2 | 157,279 | — |
| 酒器与串珠 | [copper.blend](quarter/copper.blend) | [GLB](../game/quarter/art/copper.glb) | 1 | 37,578 | — |
| 毡市 · 团窠与卷口 | [cloth.blend](quarter/cloth.blend) | [GLB](../game/quarter/art/cloth.glb) | 1 | 17,868 | — |
| 歇脚 · 货车与井 | [road.blend](quarter/road.blend) | [GLB](../game/quarter/art/road.glb) | 3 | 33,608 | — |
| 待客 · 长台、织架及灯 | [home.blend](quarter/home.blend) | [GLB](../game/quarter/art/home.glb) | 2 | 50,354 | — |
| 借宿 · 灶边 | [rest.blend](quarter/rest.blend) | [GLB](../game/quarter/art/rest.glb) | 2 | 17,906 | — |
| 门案 · 图卷与印 | [registry.blend](quarter/registry.blend) | [GLB](../game/quarter/art/registry.glb) | 2 | 38,850 | — |
| 供灯、果盘与席 | [lamps.blend](quarter/lamps.blend) | [GLB](../game/quarter/art/lamps.glb) | 1 | 16,828 | — |
| 补瓦 · 灰与红 | [tilework.blend](quarter/tilework.blend) | [GLB](../game/quarter/art/tilework.glb) | 1 | 23,442 | — |
| 余火 · 石构与断木 | [braziers.blend](quarter/braziers.blend) | [GLB](../game/quarter/art/braziers.glb) | 2 | 9,680 | — |
| 庭荫 · 屋后的秋树 | [garden.blend](quarter/garden.blend) | [GLB](../game/quarter/art/garden.glb) | 8 | 132,522 | — |
| 墙根 · 细草 | [corners.blend](quarter/corners.blend) | [GLB](../game/quarter/art/corners.glb) | 4 | 17,064 | — |
| 院中葡萄架 | [vine.blend](quarter/vine.blend) | [GLB](../game/quarter/art/vine.glb) | 1 | 22,996 | — |

## 居民与牲畜

| 名称 | Blender 工程 | 游戏模型 | 网格 | 三角面 | 骨骼 |
|---|---|---|---:|---:|---:|
| 两城 · 果商 | [fruiter.blend](quarter/fruiter.blend) | [GLB](../game/quarter/art/fruiter.glb) | 1 | 19,025 | 26 |
| 两城 · 借宿者 | [lodger.blend](quarter/lodger.blend) | [GLB](../game/quarter/art/lodger.glb) | 1 | 16,872 | 26 |
| 两城 · 掌灶人 | [cook.blend](quarter/cook.blend) | [GLB](../game/quarter/art/cook.glb) | 1 | 13,868 | 26 |
| 两城 · 负货人 | [porter.blend](quarter/porter.blend) | [GLB](../game/quarter/art/porter.glb) | 1 | 14,354 | 26 |
| 两城 · 布商 | [clothier.blend](quarter/clothier.blend) | [GLB](../game/quarter/art/clothier.glb) | 1 | 16,856 | 26 |
| 两城 · 驼夫 | [groom.blend](quarter/groom.blend) | [GLB](../game/quarter/art/groom.glb) | 1 | 13,822 | 26 |
| 两城 · 汲水人 | [water.blend](quarter/water.blend) | [GLB](../game/quarter/art/water.glb) | 1 | 16,628 | 26 |
| 两城 · 商宅主人 | [master.blend](quarter/master.blend) | [GLB](../game/quarter/art/master.glb) | 1 | 16,834 | 26 |
| 两城 · 织工 | [weaver.blend](quarter/weaver.blend) | [GLB](../game/quarter/art/weaver.glb) | 1 | 16,718 | 26 |
| 两城 · 门吏 | [guard.blend](quarter/guard.blend) | [GLB](../game/quarter/art/guard.glb) | 1 | 13,662 | 26 |
| 两城 · 书手 | [scribe.blend](quarter/scribe.blend) | [GLB](../game/quarter/art/scribe.glb) | 1 | 14,428 | 26 |
| 两城 · 远商 | [merchant.blend](quarter/merchant.blend) | [GLB](../game/quarter/art/merchant.glb) | 1 | 16,510 | 26 |
| 两城 · 瓦工 | [tiler.blend](quarter/tiler.blend) | [GLB](../game/quarter/art/tiler.glb) | 1 | 13,156 | 26 |
| 两城 · 寺僧 | [monk.blend](quarter/monk.blend) | [GLB](../game/quarter/art/monk.glb) | 1 | 12,518 | 26 |
| 两城 · 捎信人 | [errand.blend](quarter/errand.blend) | [GLB](../game/quarter/art/errand.glb) | 1 | 13,696 | 26 |
| 两城 · 双峰驼 | [camel.blend](quarter/camel.blend) | [GLB](../game/quarter/art/camel.glb) | 1 | 17,080 | 22 |
| 两城 · 枣红马 | [horse.blend](quarter/horse.blend) | [GLB](../game/quarter/art/horse.glb) | 1 | 15,174 | 22 |
| 两城 · 井边的羊 | [sheep.blend](quarter/sheep.blend) | [GLB](../game/quarter/art/sheep.glb) | 1 | 22,904 | 22 |
