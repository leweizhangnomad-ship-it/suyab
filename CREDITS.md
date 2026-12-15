# 制作与参考

**碎叶城 · 两城之间 / Suyab** 是 3D Lab 的个人游戏项目。项目方向、美术取舍、体验和验收由创作者把关，Astra 6.3 参与方案讨论、脚本编写与测试。仓库包含 Godot 运行工程、[Blender 可编辑模型](blender/)和测试数据。

## 美术与配乐

角色、服饰、建筑、场景陈设、图形纹样和游戏动作均为本项目设计。原制作流程使用 Python 生成几何体及纹样，Blender 5.3.1 检查尺寸、网格、关节和蒙皮，Godot 4.8 完成实时表现。部分模型用 Blender 脚本创建，街区模型则先程序化生成 GLB，再导入 Blender 保存可编辑工程。README 内图片均为游戏实机画面。

《暮过双城》与《十二门风起》的作曲、编配、合成及混音由 3D Lab · 碎叶城完成。二者都是当代创作。器乐单音来自 [Versilian Studios · VSCO 2 Community Edition](https://versilian-studios.com/vsco-community/)，录音由 Sam Gossner、Simon Dalzell 完成，Elan Hickler / Soundemote 参与整理。参见[上游说明](https://github.com/sgossner/VSCO-2-CE/blob/440300901dfe9275fd84e0b7763af1f8443ae62e/README.md)和 [CC0 1.0 声明](https://github.com/sgossner/VSCO-2-CE/blob/440300901dfe9275fd84e0b7763af1f8443ae62e/LICENSE)。本项目随附的是渲染完成的游戏音轨。街声、动物、炉火、风铃、脚步等音效由程序合成。

## 历史线索与创作边界

游戏设定在公元 695 年前后，取景于今天吉尔吉斯斯坦楚河谷的阿克·贝希姆遗址。街区把不同时期的资料压缩进一个黄昏。

| 画面 | 依据与取舍 |
| --- | --- |
| 旧市摊位与毡衣 | 玄奘在[《大唐西域记》卷一](https://zh.wikisource.org/wiki/大唐西域記/01)里提到商人、谷麦和葡萄。记述早于游戏设定数十年。具体摊位与人物是创作。 |
| 折门 | [《旧唐书·王方翼传》](https://zh.wikisource.org/wiki/舊唐書/卷185上)的筑城记载启发了错开的两道门。门址、尺度与拐弯路线按游戏视线设计。 |
| 大云寺与寺前红瓦 | [帝京大学发表的瓦片研究](https://teikyo-bunkazai.com/application/files/7817/7517/8023/2407.pdf)提供了灰瓦、红瓦和刻痕的依据。补瓦年代作了压缩，残刻另画，未给出推测性译文。 |
| 娜娜女神与狮子 | 家宅彩绘借鉴[片治肯特的粟特艺术](https://www.iranicaonline.org/articles/panjikant/)，属于区域参照。 |
| 旅人的十字坠 | [碎叶遗址分期](https://www.iranicaonline.org/articles/suyab/)涉及晚于故事的东方教会遗存。客舍里等人的旅人及其携带的物件为艺术推演。 |

花石庭、异影和守门人均为虚构，不对应任何真实宗教。

## 引擎与字体

本仓库不含引擎二进制、系统字库或第三方字体文件。运行时调用本机字体。自行分发包含 Godot 的程序时，请查看 [Godot 许可和第三方声明](https://godotengine.org/license/)，另请遵守[本项目素材许可](ASSETS.md)。
