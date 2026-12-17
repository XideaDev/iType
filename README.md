<div align="center">

<img src="docs/assets/app-icon.png" alt="iType" width="88" height="88" />

# iType

面向 macOS 的轻量低延迟中文拼音与流式语音输入法

![macOS](https://img.shields.io/badge/macOS-14.0%2B-18181B?style=flat-square)
![Swift](https://img.shields.io/badge/Swift-5.9-3F3F46?style=flat-square)
![librime](https://img.shields.io/badge/librime-1.17.0-18181B?style=flat-square)
![Bundle ID](https://img.shields.io/badge/Bundle%20ID-com.iType.app-3F3F46?style=flat-square)

</div>

iType 结合 `librime` 中文输入引擎与低延迟流式语音识别能力，提供原生候选体验、三形态可定制语音胶囊与单色设置中心，兼顾低内存驻留与即装即用的输入效率。

---

## 核心亮点

- **Rime 多词库共享**：内置雾凇、万象、薄荷三套拼音词库方案一键切换，共享同一份个人词频与自造词库（`itype_shared.userdb`）。
- **三形态解耦语音胶囊**：支持 **06 磁吸分体 Pro（默认）**、**03 一体极简微丸** 与 **04 声学坍缩圆球**，图标、圆球动效与底层识别通道完全解耦。
- **零剪贴板跨输入法上屏**：语音文本在 iType 内走 InputMethodKit 原子提交，在其他输入法状态下通过 `CGEvent` Unicode 分块直接注入，全程不读写系统剪贴板。
- **独立单色设置中心**：`iTypeSettings` 作为独立辅助进程运行，关闭窗口即释放内存，支持实时动效预览、延迟监控与一键备份。

---

## 功能特性

### 1. 中文拼音引擎与智能排序

- **引擎与词库**：基于 `librime 1.17.0`（集成 `librime-lua`、`librime-octagram` 与 `librime-predict`），支持 **雾凇拼音（`rime-ice`）**、**万象拼音（`rime_wanxiang`）**、**薄荷拼音（`oh-my-rime`）**，并支持词库增量检查与更新。
- **候选排序与防抖管线**：
  - `CandidatePipeline` 按音节长度自适应调节拉取上限（收起态紧缩预算、展开网格按需拉全）。
  - `CandidateDeduplicator` 对候选做语义去重并完整保留原始 Rime 索引。
  - `UserRankingEngine` 记录个人选用偏好，误选词连续删除三次后自动沉降 10 天，`Shift+Delete` 支持手动屏蔽错词。
  - `EmitHistory` 按宿主应用 Bundle ID 隔离短时上下文，提升专有词复现命中率。
  - `PinyinTypoAugmenter` 识别相邻键误触、字符换位与漏打元音，不劫持正常全拼与简拼输入。
- **原生候选框与中文排版**：跟随系统与当前宿主窗口深浅色自适应，`Tab` / `↓` 展开多行候选网格；内置数字后半角标点、回车递增编号列表、成对符号补全、中英与数字间自动空格以及模糊拼音配置。

### 2. 三形态解耦式流式语音输入（Voice Hub）

| 06 磁吸分体 Pro · 轨迹环绕 | 06 磁吸分体 Pro · 实时出字与尾波 | 04 声学坍缩圆球 · 有机声纹环 |
| :---: | :---: | :---: |
| <img src="docs/assets/hud-split-orbit.png" alt="06 磁吸分体 Pro 轨迹环绕" height="60" /> | <img src="docs/assets/hud-split-stream.png" alt="06 磁吸分体 Pro 实时出字与尾波" height="60" /> | <img src="docs/assets/hud-morphing-orb.png" alt="04 声学坍缩圆球" height="60" /> |

- **三种胶囊形态**：
  - **06 磁吸分体 Pro（默认）**：独立圆形圆球搭配右侧微胶囊，实时出字后直接在胶囊内流动展示文字与尾波。
  - **03 一体极简微丸**：紧凑一体胶囊，可选前置图标或呼吸圆点与 11 根离散频谱。
  - **04 声学坍缩圆球**：收听期间仅显示 36pt 独立声学圆球及有机/同心声纹环，出字瞬间平滑展开展示文本。
- **外观与 `60fps` 抗锯齿动效**：提供 10 款单色线性图标、3 种圆球样式（实心底框 / 极简线条 / 仅留声波）、3 种色调（跟随外观 / 深色石墨 / 浅色雾白），以及 6 种 `60fps` 动效（声波脉动、声纹涟漪、轨迹环绕、灵动跃动、静谧呼吸、静止无动效）；采用 `@3x` 超采样矢量缓存与连续解析渐变路径保证 Retina 显示器边缘顺滑。
- **低延迟音频采集与零剪贴板上屏**：基于 CoreAudio 采集与 `150ms` 滚动 Pre-Roll 缓冲避免首字吞音，结合 `libopus` 编码；支持点按听写、按住说话（Push-to-Talk）、静音自动结束、录音压低系统媒体音量与自动剔除口头禅。无论当前系统处于 iType 还是其他输入法，识别结果均直接原子上屏，绝不污染系统剪贴板。
- **识别引擎与外观解耦**：内置豆包、微信、千问、Chatterfly 与八哥说等多条流式语音通道，可随时切换识别通道而不影响胶囊外观与动效设置。

### 3. 独立可视化设置中心（`iTypeSettings`）

- 采用左栏单色导航的 6 分区结构：**输入**、**语音**、**文本**、**剪贴板**、**快捷键**、**高级**，支持关键词全局实时检索与默认失焦的简洁交互。
- **实时预览与可观测性**：语音设置页内置顶部胶囊实时微缩预览与 6 张动效卡片的同步动态展示；高级页内置 `P50` 延迟统计、用户词库统计、配置与个人词库 ZIP 备份/导入导出及诊断日志打包。

### 4. V 模式工具箱、AI 文本处理与剪贴板

- **V 模式快捷工具箱**：中文状态下输入 `v` 呼出快捷命令面板（继续输入英文词自动放行），支持 `v128*6+50` 实时算式与人民币大写、纯数字转中文大写/序号，以及 `vj`（剪贴板）、`vc`（常用语）、`vy`（语音）、`ve`（分类符号）、`vf`（翻译）、`vr`（改写）、`vd`（日期时间）、`vs`（设置）。
- **AI 划词翻译与润色**：支持配置兼容 OpenAI 接口的服务商（含多模型管理），选中屏幕文本或在输入结束后双击修饰键触发双向翻译与逐词 Diff 润色改写。
- **图文剪贴板与常用语**：默认快捷键呼出本地剪贴板历史，支持按来源应用检索文本、图片与链接并自动过滤常见密码管理器的敏感条目；支持以拼音首字母触发常用语置顶候选。

---

## 环境要求与快速开始

### 环境要求

- macOS 14.0+
- Xcode 16.0+
- `xcodegen`（可通过 `brew install xcodegen` 安装）

### 获取依赖、编译与安装

```bash
git clone https://github.com/XideaDev/iType.git
cd iType

# 拉取 librime 预编译库与拼音词库资源
./scripts/bootstrap.sh

# Release 编译、签名并部署至 /Library/Input Methods/iType.app
./scripts/install.sh
```

若需要生成面向终端用户分发的安装器压缩包，可运行：

```bash
./scripts/build_installer_zip.sh
```

---

## 项目结构与内置自检

### 目录说明

| 路径 | 说明 |
|---|---|
| `Sources/iType/` | 输入法主体（`ITypeController`、Rime 引擎封装、排序去重管线、语音识别、V 模式与 HUD 渲染） |
| `Sources/iTypeSettings/` | 独立设置辅助进程入口（按 `--section=` 参数直达分区与预览自检） |
| `Sources/iTypeInstaller/` | 独立安装向导应用（权限引导、系统安装与 TIS 注册刷新） |
| `Vendor/opus/` | `libopus` 静态库与头文件 |
| `scripts/` | 依赖拉取、Release 构建、本地热安装与打包脚本 |
| `project.yml` | XcodeGen 工程描述文件 |

### 内置验证命令

完成部署后，可直接运行内置的烟雾测试、体验链路自检与离屏渲染校验：

```bash
# Rime 词库与拼音引擎烟雾测试
"/Library/Input Methods/iType.app/Contents/MacOS/iType" --smoke-test

# 24 项核心体验与上屏链路自检
"/Library/Input Methods/iType.app/Contents/MacOS/iType" --self-test-experience

# 设置页 54 组语音胶囊微缩预览离屏渲染自检
"/Library/Input Methods/iType.app/Contents/Helpers/iTypeSettings.app/Contents/MacOS/iTypeSettings" --self-test-preview

# 10 个语音 HUD 形态、动效与深浅色场景离屏 PNG 校验
"/Library/Input Methods/iType.app/Contents/MacOS/iType" --verify-hud-render /tmp/itype_hud_verify
```

---

## 隐私说明

- **本地打字与词频完全离线**：常规键盘输入、Rime 查词、个性化排序及剪贴板过滤均在本地完成，不上传用户打字内容，遇到安全密码框时自动跳过记录与历史学习。
- **云端能力仅按需调用**：语音识别与 AI 润色/翻译仅在你主动按下快捷键触发时，将当前音频流或待处理文本发送至你所选定的目标接口。
