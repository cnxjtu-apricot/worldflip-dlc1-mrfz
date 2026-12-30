# 角色素材

[角色预览](角色预览.html) · [全员正面总览](正面总览.html) · [应用索引](index.json) · [原稿列表](干员索引.csv)

这里是项目统一的干员美术源目录。每个子目录只放一位角色或一种职业形态的文件。473 个角色与形态均有两档正面稿、动作、特效和技能切入立绘。解压整个文件夹即可离线预览。点「全部」搜索姓名、英文名、游戏编号、职业或技能，打开角色后可逐帧查看已有动作，也能从右上角打开原目录。

## 从程序取用

读取同级 `index.json`，用角色卡的完整 `id` 查找，不依赖排列顺序。每个 `files` 路径都相对本目录，保留文件名中的大小写。下面以银灰为例。

```js
const library = require('./index.json')
const silver = library.find(op => op.id === 'char_172_svrash')
const portrait = silver.files.large.front     // 银灰_172/front_large.png
const pose = silver.files.small.actor         // 银灰_172/small.png
const timeline = silver.files.small.timeline  // 银灰_172/small.json
const illustration = silver.files.cutin       // 银灰_172/cutin.png
```

- 目录为 `角色名_游戏编号`。编号 `code` 取自 ID 的数字段，保留前导零，例如 `12F_009`。图鉴序号 `number` 用于排序，模式专属干员允许为空。阿米娅不同形态各自保留完整角色 ID。
- `front_small.png` 和 `front_large.png` 是两档原始正面稿，各有同名 Aseprite 源文件。对应字段为 `files.small.front`、`files.large.front` 和各自的 `source`。所有已接入形态均可读取 `sets`。后续导入仅有原稿的角色时，`sets` 可为空。
- 有动作的角色另有两档图集、帧序、分层工程和独立的 `cutin.png`。手动技能可先出名单和切入图，再按出手帧播放动作。高频自动技可直接取出手与命中层。
- 预览页读取随索引生成的 `index.js`，可用 `角色预览.html#char_172_svrash` 直接定位。预览使用动作的帧时长，页面会重复播放所选动作。金色下划线标记事件帧。

## 文件和坐标

| 文件前缀 | 原稿 | 人物单帧 | 特效单帧 | 人物图左上角在特效帧中的位置 | 朝向 |
|---|---|---|---|---|---|
| `small` 弹珠人 | 15 × 16 | 31 × 32 | 112 × 96 | (24, 32) | 正面、背面 |
| `large` 细绘版 | 31 × 32 | 63 × 64 | 224 × 192 | (48, 64) | 正面 |

- 每档的 `.aseprite` 包含可编辑的身体、表情、前后装备、手臂等分层，`_fx.aseprite` 保存带人物参考的特效分层。地影默认隐藏。人物和特效共用动作标签与帧序。
- 人物图集无后缀，`_gear` 单独显示装备与手臂，`_shadow` 单独显示地影。`_fx` 是人物与特效合成，`_effects` 仅含特效。需要前后遮挡时从下往上依次绘制 `_under`、人物、`_flash`、`_trail`、`_hit`。人物图已含装备，不要重复覆盖。PNG 采用最近邻采样，所有透明区均可直接叠放。
- 常规图集每行 8 列。读取 `small.json` 或 `large.json`。在 `clips` 查标签，`start` 加段内帧号即为图集帧号，除以 8 取整得行，余数为列。JSON 帧号从 0 起，预览按钮从 1 起。`ms` 为各帧毫秒数，`events[].ms` 为从该段开始算的时间。`view` 只用于离线取景。
- `anchors` 与图集帧号对应，原点为单帧左上，右为正 X，下为正 Y。`body.foot`、`pivot`、`grip`、`tip` 分别记录基准脚点、中心、握点及出射点。`fx.impact` 是主落点，`fx.targets` 是示意落点列表。战斗中一格取角色原稿高度，实际目标和伤害范围由角色卡及场地判定。特效图集的留白、示意落点及粒子边缘不参与判定。

## 播放与持续期

- 动作含 `idle` 呼吸、`walk` 移动、`deploy` 落地、`launch` 起弹、`hurt` 受击、`down` 退场、`victory` 庆祝、`ready` 就绪、`attack` 攻击或治疗、`skill` 释放。弹珠人增加 `back_` 朝向，正面用 `front_`。安洁莉娜的攻击段仅在技能期间使用。
- 29 人有持续段。释放后按 `hold` 的 `loop` 及角色卡时长处理。攻击型强化可以在有效出手时另播技能攻击帧。预览页循环所选段以便观察，接入时要区分单次与循环。伤害、技力及治疗只由战斗时钟结算，切勿把展示用的重复播放再次计入。
- 巡林者与克洛丝的两次出手相隔 100 毫秒，翎羽相隔 200 毫秒，德克萨斯相隔 150 毫秒。能天使每轮有五个出射事件，目标退场后可取消余弹。白雪在 `anchor` 时将飞镖移交到落点，只循环轨迹层第 5 至 7 帧，500 毫秒一轮，共三轮。艾雅法拉按当前圆域每半秒喷发一轮。
- 砾的首次部署事件含 `firstDeployment`。屏障衰减段只有一遍，共 4 秒。雷蛇与远山结束后播放 `tired`，分别为 1.5 秒和 3 秒。白面鸮按 900 毫秒一轮治疗。
- 伊芙利特的普通合成帧用于展示火带方向。战场上可用人物帧叠加独立的 [弹珠人五格火带](伊芙利特_134/small_field.png) 或 [细绘版五格火带](伊芙利特_134/large_field.png)，避免重复绘制合成帧中的火焰。对应 `_field.aseprite` 有地面余烬、火舌、热星三层。每行 4 帧，单帧 80 × 32 或 160 × 64，250 毫秒一帧。以 `field.origin` 对齐前方第一格近边，`centers` 标记五格中心，正向长度合计五个角色身高。维持 6 秒。预览页选「五格火带」即可查看。

## 动作与技能来源

完整名单、技能说明和原作修订记录见[全员设计表](../角色设计/干员角色卡设计.xlsx)，逐人动作见[分镜表](../角色设计/动作分镜.tsv)。下表保留最早接入的 38 人的动作来源。窗口为本作移植设计。个人目录中的图集不包含游戏状态或伤害结算。

| 干员 | ID | 星级与职业 | 技能 | 本作窗口 | 立绘 |
|---|---|---|---|---|---|
| [Lancet-2](角色预览.html#char_285_medic2) | `char_285_medic2` | 一星医疗 | [借用 芙蓉 S1 治疗强化·α型](https://prts.wiki/index.php?oldid=442332) | 5秒 | [查看](Lancet-2_285/cutin.png) |
| [Castle-3](角色预览.html#char_286_cast3) | `char_286_cast3` | 一星近卫 | [借用 玫兰莎 S1 攻击力强化·α型](https://prts.wiki/index.php?oldid=442324) | 6秒 | [查看](Castle-3_286/cutin.png) |
| [夜刀](角色预览.html#char_502_nblade) | `char_502_nblade` | 二星先锋 | [借用 清道夫 S2 冲锋号令·攻击](https://prts.wiki/index.php?oldid=446598) | 5秒 | [查看](夜刀_502/cutin.png) |
| [黑角](角色预览.html#char_500_noirc) | `char_500_noirc` | 二星重装 | [借用 米格鲁 S1 防御力强化·α型](https://prts.wiki/index.php?oldid=446555) | 6秒 | [查看](黑角_500/cutin.png) |
| [巡林者](角色预览.html#char_503_rang) | `char_503_rang` | 二星狙击 | [借用 克洛丝 S1 二连射·自动](https://prts.wiki/index.php?oldid=442329) | 下次射击 | [查看](巡林者_503/cutin.png) |
| [杜林](角色预览.html#char_501_durin) | `char_501_durin` | 二星术师 | [借用 史都华德 S1 强力击·α型](https://prts.wiki/index.php?oldid=442334) | 下次攻击 | [查看](杜林_501/cutin.png) |
| [12F](角色预览.html#char_009_12fce) | `char_009_12fce` | 二星术师 | [借用 远山 S1 战术咏唱·β型](https://prts.wiki/index.php?oldid=446725) | 6秒 | [查看](12F_009/cutin.png) |
| [芬](角色预览.html#char_123_fang) | `char_123_fang` | 三星先锋 | [S1 冲锋号令·α型](https://prts.wiki/index.php?oldid=442321) | 瞬发 | [查看](芬_123/cutin.png) |
| [香草](角色预览.html#char_240_wyvern) | `char_240_wyvern` | 三星先锋 | [S1 冲锋号令·援军](https://prts.wiki/index.php?oldid=442322) | 6秒 | [查看](香草_240/cutin.png) |
| [翎羽](角色预览.html#char_192_falco) | `char_192_falco` | 三星先锋 | [S1 迅捷打击·α型](https://prts.wiki/index.php?oldid=442323) | 6秒 | [查看](翎羽_192/cutin.png) |
| [玫兰莎](角色预览.html#char_208_melan) | `char_208_melan` | 三星近卫 | [S1 攻击力强化·α型](https://prts.wiki/index.php?oldid=442324) | 8秒 | [查看](玫兰莎_208/cutin.png) |
| [卡缇](角色预览.html#char_209_ardign) | `char_209_ardign` | 三星重装 | [S1 生命回复·α型](https://prts.wiki/index.php?oldid=446499) | 瞬发 | [查看](卡缇_209/cutin.png) |
| [米格鲁](角色预览.html#char_122_beagle) | `char_122_beagle` | 三星重装 | [S1 防御力强化·α型](https://prts.wiki/index.php?oldid=446555) | 7秒 | [查看](米格鲁_122/cutin.png) |
| [克洛丝](角色预览.html#char_124_kroos) | `char_124_kroos` | 三星狙击 | [S1 二连射·自动](https://prts.wiki/index.php?oldid=442329) | 瞬发（下次射击） | [查看](克洛丝_124/cutin.png) |
| [安德切尔](角色预览.html#char_211_adnach) | `char_211_adnach` | 三星狙击 | [S1 攻击力强化·α型](https://prts.wiki/index.php?oldid=442330) | 8秒 | [查看](安德切尔_211/cutin.png) |
| [炎熔](角色预览.html#char_121_lava) | `char_121_lava` | 三星术师 | [S1 战术咏唱·α型](https://prts.wiki/index.php?oldid=442331) | 7秒 | [查看](炎熔_121/cutin.png) |
| [芙蓉](角色预览.html#char_120_hibisc) | `char_120_hibisc` | 三星医疗 | [S1 治疗强化·α型](https://prts.wiki/index.php?oldid=442332) | 8秒 | [查看](芙蓉_120/cutin.png) |
| [梓兰](角色预览.html#char_278_orchid) | `char_278_orchid` | 三星辅助 | [S1 迅捷打击·α型](https://prts.wiki/index.php?oldid=446740) | 7秒 | [查看](梓兰_278/cutin.png) |
| [夜烟](角色预览.html#char_141_nights) | `char_141_nights` | 四星术师 | [S2 赤色之瞳](https://prts.wiki/index.php?oldid=442336) | 7秒 | [查看](夜烟_141/cutin.png) |
| [远山](角色预览.html#char_109_fmout) | `char_109_fmout` | 四星术师 | [S2 命运](https://prts.wiki/index.php?oldid=446725) | 8秒 | [查看](远山_109/cutin.png) |
| [杰西卡](角色预览.html#char_235_jesica) | `char_235_jesica` | 四星狙击 | [S2 掩护烟幕](https://prts.wiki/index.php?oldid=442343) | 7秒 | [查看](杰西卡_235/cutin.png) |
| [流星](角色预览.html#char_126_shotst) | `char_126_shotst` | 四星狙击 | [S2 碎甲击·扩散](https://prts.wiki/index.php?oldid=442344) | 瞬发 | [查看](流星_126/cutin.png) |
| [白雪](角色预览.html#char_118_yuki) | `char_118_yuki` | 四星狙击 | [S2 凝武](https://prts.wiki/index.php?oldid=446384) | 7秒 | [查看](白雪_118/cutin.png) |
| [砾](角色预览.html#char_237_gravel) | `char_237_gravel` | 四星特种 | [S2 鼠群](https://prts.wiki/index.php?oldid=446514) | 4秒 | [查看](砾_237/cutin.png) |
| [阿消](角色预览.html#char_277_sqrrel) | `char_277_sqrrel` | 四星特种 | [S2 高压水炮](https://prts.wiki/index.php?oldid=446399) | 瞬发 | [查看](阿消_277/cutin.png) |
| [白面鸮](角色预览.html#char_128_plosis) | `char_128_plosis` | 五星医疗 | [S2 脑啡肽](https://prts.wiki/index.php?oldid=446385) | 10秒 | [查看](白面鸮_128/cutin.png) |
| [凛冬](角色预览.html#char_115_headbr) | `char_115_headbr` | 五星先锋 | [S2 乌萨斯战吼](https://prts.wiki/index.php?oldid=446537) | 3秒 | [查看](凛冬_115/cutin.png) |
| [德克萨斯](角色预览.html#char_102_texas) | `char_102_texas` | 五星先锋 | [S2 剑雨](https://prts.wiki/index.php?oldid=446418) | 单次释放 | [查看](德克萨斯_102/cutin.png) |
| [芙兰卡](角色预览.html#char_106_franka) | `char_106_franka` | 五星近卫 | [S2 极致锋度](https://prts.wiki/index.php?oldid=446432) | 8秒 | [查看](芙兰卡_106/cutin.png) |
| [因陀罗](角色预览.html#char_155_tiger) | `char_155_tiger` | 五星近卫 | [S2 裂魂](https://prts.wiki/index.php?oldid=446708) | 8秒 | [查看](因陀罗_155/cutin.png) |
| [拉普兰德](角色预览.html#char_140_whitew) | `char_140_whitew` | 五星近卫 | [S2 狼魂](https://prts.wiki/index.php?oldid=446510) | 5秒 | [查看](拉普兰德_140/cutin.png) |
| [雷蛇](角色预览.html#char_107_liskam) | `char_107_liskam` | 五星重装 | [S2 反击电弧](https://prts.wiki/index.php?oldid=451756) | 7秒 | [查看](雷蛇_107/cutin.png) |
| [能天使](角色预览.html#char_103_angel) | `char_103_angel` | 六星狙击 | [S3 过载模式](https://prts.wiki/index.php?oldid=448572) | 5秒 | [查看](能天使_103/cutin.png) |
| [推进之王](角色预览.html#char_112_siege) | `char_112_siege` | 六星先锋 | [S2 跃空锤](https://prts.wiki/index.php?oldid=446627) | 下次有效直击 | [查看](推进之王_112/cutin.png) |
| [伊芙利特](角色预览.html#char_134_ifrit) | `char_134_ifrit` | 六星术师 | [S3 灼地](https://prts.wiki/index.php?oldid=446705) | 6秒 | [查看](伊芙利特_134/cutin.png) |
| [艾雅法拉](角色预览.html#char_180_amgoat) | `char_180_amgoat` | 六星术师 | [S3 火山](https://prts.wiki/index.php?oldid=446390) | 5秒 | [查看](艾雅法拉_180/cutin.png) |
| [安洁莉娜](角色预览.html#char_291_aglina) | `char_291_aglina` | 六星辅助 | [S3 秘杖·反重力模式](https://prts.wiki/index.php?oldid=446369) | 6秒 | [查看](安洁莉娜_291/cutin.png) |
| [银灰](角色预览.html#char_172_svrash) | `char_172_svrash` | 六星近卫 | [S3 真银斩](https://prts.wiki/index.php?oldid=446729) | 8秒 | [查看](银灰_172/cutin.png) |
