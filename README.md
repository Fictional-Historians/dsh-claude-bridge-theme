**中文免责声明（非官方）：本项目仅是 DeepSeek Harness（DSH）独立实例 + Claude Code 桥接 + DeepSeek API + Claude 风格主题 + MCP/Skills + 静默启动的本地主题、桥接与配置模板，非 Anthropic/Claude/DeepSeek 官方软件；不打包官方二进制；Claude 仅指视觉风格与兼容目标；需自行安装官方程序并自备 API Key；禁止冒充官方收费或误导。**

**English Disclaimer:** This project is only a local theme, bridge and configuration template for an isolated DeepSeek Harness (DSH) instance with Claude Code CLI + DeepSeek API + Claude-style theme + MCP/Skills + silent launch. It is **not** official Anthropic/Claude/DeepSeek software; no official binaries are bundled; "Claude" refers only to visual style and compatibility target; you must install official applications yourself and provide your own API Key; impersonating official products, charging fees, or misleading users is prohibited.

> 【MC赤石科技 3.0 研发成功】
>
> 农场运作流程：DSH 穿上 Claude 马鞍狂奔，DSH-Claude 伪装成 DSH 后再套上 Claude 的 cos 服，最后由本机 Claude Code 牵着 DeepSeek 在后厨拉磨。
>
> 通俗翻译：外壳=独立二号 DSH + Claude 主题/品牌覆盖层；功能=完整 DSH 工作台；引擎=Claude Code CLI 桥接；大脑=DeepSeek API + MCP/Skills；原版一号 DSH 不动作为保底。
>
> 免责声明：本项目非官方，仅本地主题/桥接/自动化配置模板，不包含官方二进制；Claude/马鞍/cos服/赤石科技等仅作玩笑和技术隐喻；需自行安装官方软件并自备 API Key；禁止冒充官方收费或误导。

# DSH Claude Workbench Template — DeepSeek Harness 独立实例 + Claude 风格主题 + Claude Code 桥接


## 一句话看懂（通俗版）

这是一个 Windows 一键部署模板：把官方 DeepSeek Harness（DSH）复制成一个独立的二号工作台，给 DSH 前端换上 Claude 风格主题和品牌显示层，再通过 Claude Code CLI 桥接接入 DeepSeek API。它保留完整 DSH 工作台、插件市场、MCP/Skills、静默启动、关闭全退、Claude 图标和本地独立更新，同时不改动原版一号 DSH，可随时回滚或卸载。

<p align="center">
  <img src="docs/screenshots/overview.png" alt="DSH Claude Workbench Template 功能介绍图：DSH 外壳 + Claude 风格主题 + Claude Code 桥接 + DeepSeek API + MCP / Skills / 插件市场 / 独立实例 / 静默启动 / 回滚" width="860">
</p>

<p align="center"><sub>项目介绍示意图（由即梦 AI 生成，仅作功能概览；界面与架构以实际项目为准）</sub></p>

### 它包含什么

- **独立二号 DSH**：独立 `DSH_HOME`、独立 Electron 数据目录、独立 Claude 配置目录，可与原版一号共存
- **Claude 前端体验**：Claude 风格主题 + 品牌覆盖层 + 桌面/窗口/托盘 Claude 图标
- **Claude Code 后端桥接**：通过 `dsh-plugin-claude` 调用本机 Claude Code CLI
- **模型连接**：默认走 DeepSeek API（Anthropic 兼容端点），API Key 用 Windows DPAPI 加密保存
- **完整工作台能力**：保留插件市场 dshmarket、MCP、Skills、工作区与会话能力
- **日常使用优化**：桌面 Claude 快捷方式、静默启动、关闭主窗口完整退出、本地独立更新、回滚/卸载

**直白技术摘要：** 面向 Windows 的 DeepSeek Harness（DSH）隔离工作台自动化部署模板。把官方 DSH Desktop 外壳复制到一个独立目录（独立 `DSH_HOME`、独立 Electron user-data-dir、独立 `CLAUDE_CONFIG_DIR`），通过 `dsh-plugin-claude` 桥接本机 Claude Code CLI，连接 DeepSeek API（Anthropic 兼容端点），附带 Claude 风格主题、品牌覆盖层、静默启动、图标替换、关闭即完全退出、本地独立更新、回滚/卸载脚本，以及可选的 MCP/Skills 配置指引。原版 DSH 与旧会话保持不变作为保底。

> 本项目是社区模板，**不是 Anthropic 或 DeepSeek 官方项目**，与两家公司无隶属或背书关系。
> 仓库只包含脚本、配置模板、品牌显示覆盖层源码与图标资源，**不包含** DeepSeek Harness、Claude Code CLI、`app.asar`、`DeepSeek Harness.exe`、Electron 或任何用户数据/凭据。
> 请自行遵守 DeepSeek、Anthropic 等软件的许可与服务条款；默认图标与 Claude 名称/标志可能涉及商标，见 [`assets/ICON_LICENSE.md`](assets/ICON_LICENSE.md)。

---

## 三步快速开始

> 环境要求：Windows 10/11；已安装官方 **DeepSeek Harness Desktop**；Node.js 22+；Claude Code CLI；建议安装 7-Zip（本地独立更新解包需要）。安装脚本不需要管理员权限。

### 1. 获取仓库

```powershell
git clone <你的 GitHub 仓库地址>
cd dsh-claude-bridge-theme
```

也可以直接下载 ZIP 并解压。

### 2. 双击 `安装.bat`（或 `setup.bat`）并粘贴一次自己的 DeepSeek API Key

- 双击仓库根目录的 **`安装.bat`** 或 **`setup.bat`**；
- 按提示选择安装目录；
- 出现 `DeepSeek API Key` 提示时粘贴自己的 Key（隐藏输入、不回显、不写日志）；
- 脚本会用 Windows DPAPI（CurrentUser）加密保存到 `<安装目录>\secrets\deepseek_key.dpapi`，并生成 `scripts\get-deepseek-key.ps1`、`start-claude.ps1`、`launch-hidden.vbs`。

也可以命令行运行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1
```

脚本会：
- 提示选择安装目录（默认全新独立目录：若存在 F 盘则默认 `F 盘\Claude-Workbench`，否则 `系统盘\Claude-Workbench`；已存在时自动换成 `Claude-Workbench-2` 等新目录）；安装前会检查本机已有 DSH 程序目录和原版 `.dsh` 用户目录，**拒绝覆盖已有程序或用户数据**；
- 检查 Node.js / Claude Code CLI / 官方 DSH 安装位置；
- 复制官方 DSH 应用到隔离目录 `app\`；
- 建立独立的 `data\`、`workspace\`、`claude-home\`、`assets\`、`overrides\`、`backups\`；
- 下载并校验固定版本的桥接、主题、插件市场包，安装到隔离的 `desktop` profile；
- 生成品牌覆盖层与图标资源；
- 首次运行时以隐藏输入方式询问 DeepSeek API Key，并使用 **Windows DPAPI（当前用户）** 加密保存到 `<安装目录>\secrets\deepseek_key.dpapi`，不落明文；
- 在隔离应用副本上应用静默退出、图标、AUMID、本地独立更新补丁（修改前自动备份）；
- 创建桌面 **Claude** 快捷方式（静默启动、无管理员、Claude 图标）。

如果缺少 Claude Code CLI，可先执行：

```powershell
npm install -g @anthropic-ai/claude-code
```

或重新运行安装脚本并加 `-InstallPrereqs`。缺少 7-Zip 时可安装 `winget install --id 7zip.7zip -e`，或传入 `-SevenZipPath <path>`。

> 提示：完整参数可通过 `Get-Help .\scripts\install.ps1 -Full` 查看；常用参数：`-InstallRoot`、`-DshSource`、`-ClaudeExecutable`、`-SevenZipPath`、`-ResetApiKey`。

### 3. 双击桌面 **Claude**，首次按提示登录一次 DSH

首次进入隔离工作台时，如果 DSH 页面要求登录账号，**手动登录一次**即可；登录态保存在隔离目录的 `data\` / `claude-home\` 内，不会提交到仓库。之后日常只需双击桌面 `Claude` 直接使用。

桥接插件会调用本机 Claude Code CLI，并使用安装时 DPAPI 加密保存的 DeepSeek API Key。

### 两层输入与登录说明（重要）

| 输入项 | 何时输入 | 保存位置 | 用途 |
|---|---|---|---|
| **DeepSeek API Key** | 安装时输入一次（`安装.bat` / `setup.bat`），以后可用 `更换API密钥.bat` 重新输入覆盖 | `<安装目录>\secrets\deepseek_key.dpapi`（Windows DPAPI CurrentUser 加密，启动时仅在内存解密） | Claude Code CLI 通过 DeepSeek 的 Anthropic 兼容端点调用模型 |
| **DSH 账号** | 首次启动隔离二号时如页面提示，需要手动登录一次 | 隔离目录 `data\`（以及 `claude-home\` 内对应的本地会话数据） | DSH 界面账号与工作台功能；不会写入仓库 |

- 默认模型配置固定为 `provider: claude-code` / `model: default`，不会误走 DSH 账号内置模型产生额外扣费。
- 需要更换 DeepSeek API Key 时，双击安装目录（或仓库根目录）里的 **`更换API密钥.bat`**，重新输入即可覆盖 DPAPI 加密文件，无需重装。
- 所有脚本路径均使用 `$PSScriptRoot`、环境变量或安装时用户选择的目录，不写死个人用户名或固定盘符路径。

---

## 架构图

```text
┌──────────────────────────── 隔离安装目录（默认 F 盘下的 Claude 目录）────────────────────┐
│                                                                                      │
│  ┌──────────────┐     ┌──────────────────────┐     ┌────────────────────────────┐     │
│  │ 桌面 Claude   │────▶│  launch-hidden.vbs   │────▶│  start-claude.ps1          │     │
│  │ 快捷方式      │     │  (silent launcher)   │     │  env 隔离 + DPAPI 内存注入  │     │
│  └──────────────┘     └──────────────────────┘     └─────────────┬──────────────┘     │
│                                                                 │                    │
│  ┌──────────────────────────────────────────────────────────────▼─────────────────┐  │
│  │ DSH Desktop 隔离副本（app\） — 任务栏/托盘/窗口 Claude 图标 + 本地更新修复       │  │
│  │  ┌──────────────────────┐   ┌──────────────────────────────┐                    │  │
│  │  │ dsh-plugin-claude    │──▶│ Claude Code CLI (本机全局安装)│──▶ DeepSeek API    │  │
│  │  │ Claude 桥接插件 0.1.2 │   │ CLAUDE_CONFIG_DIR 隔离目录    │   Anthropic 兼容端点│  │
│  │  └──────────────────────┘   └──────────────────────────────┘                    │  │
│  │  ┌──────────────────────┐   ┌──────────────────────────────┐                    │  │
│  │  │ dsh-theme-claude     │   │ claude-brand-overlay（品牌层）│                    │  │
│  │  │ 主题 1.4.0            │   └──────────────────────────────┘                    │  │
│  │  └──────────────────────┘                                                        │  │
│  │  ┌──────────────────────┐   ┌──────────────────────────────┐                    │  │
│  │  │ dshmarket 1.89.1     │   │ MCP: fetch / searxng / context7│（用户自行配置）    │  │
│  │  └──────────────────────┘   └──────────────────────────────┘                    │  │
│  └───────────────────────────────────────────────────────────────────────────────┘  │
│                                                                                      │
│  data\        DSH_HOME、profile、session、缓存                                        │
│  claude-home\ CLAUDE_CONFIG_DIR（Claude Code 账号/配置/会话）                         │
│  workspace\   默认工作区                                                              │
│  backups\     补丁前备份与更新前旧 app 备份                                           │
└──────────────────────────────────────────────────────────────────────────────────────┘
```

## 隔离原理与回滚

- 启动脚本设置 `DSH_HOME=<安装目录>\data`、`--user-data-dir=<安装目录>\data\electron`、`CLAUDE_CONFIG_DIR=<安装目录>\claude-home`，同时清理从外部继承的相关环境变量。
- `app\` 是从官方 DSH 安装目录复制出的独立副本；补丁只作用于这个副本。
- 不修改系统已安装的原版 DSH、原版用户目录 `.dsh`、旧快捷方式或任何旧会话；**绝不读写、复制原一号 `.dsh` 中的旧会话、旧凭据或旧插件**（仅在安装前做存在性检测并提示，不会读取内容）。
- **允许一号与二号同时共存**；安装只写入用户选择的全新独立目录，卸载二号只清理二号自己的文件和快捷方式，**不会影响一号 DSH**。
- 启动脚本启动前清空继承的 `DSH_*`、`ELECTRON_*`、`ANTHROPIC_*`、`CLAUDE_*`、`DEEPSEEK_*` 环境变量，然后强制设置独立的 `DSH_HOME`、`--user-data-dir`、`DSH_PROFILE=desktop`、`DSH_PROFILE_DIR`、`CLAUDE_CONFIG_DIR`。
- 端口不固定占用 3080/6200 或任何已有 DSH 端口：DSH Desktop 自带 desktop-host 始终使用 `--host 127.0.0.1 --port 0`，由系统分配随机回环端口；启动脚本还会清空继承的 `DSH_PORT` / `DSH_WEB_PORT`。
- 桌面快捷方式只新建自己的 Claude 快捷方式；如果同名 `Claude.lnk` 已存在且不属于本安装目录，安装脚本会**提示用户换名**，绝不覆盖其他 DSH 或用户快捷方式。
- 安装或更新前会备份 `resources\app.asar`、`resources\tray.ico`、`resources\icon.png`、`resources\app-update.yml` 以及已有桌面快捷方式到 `backups\install-*`。
- 回滚：
  ```powershell
  powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\rollback.ps1 -InstallRoot <安装目录>
  ```
- 卸载（默认保留用户数据）：
  ```powershell
  powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1 -InstallRoot <安装目录>
  ```
  彻底删除数据可加 `-RemoveUserData`；删除 DPAPI 密钥可加 `-RemoveApiKey`。

## 已解决的坑点

| 问题 | 模板中的处理 |
|---|---|
| 登录态/账号数据互相污染 | 独立的 `data\` 与 `claude-home\`，启动脚本清理外部环境变量并显式隔离 |
| 更新辅助脚本随主进程退出被终止 | 通过 `cmd.exe /c start "" /b powershell.exe ...` 启动独立更新辅助进程，并先把更新包装到临时目录，再切换 app 并重启 |
| 纯对话预设联网/MCP 被拦截 | chat 预设的 `tool-registry-native` 白名单在 `web_search` / `web_fetch` 之外加入 `claude_tool`，避免 Claude Code 桥接的工具调用被 DSH 判定为 unknown tool |
| DSH 0.4 升级后 Claude 主题变回白色 | 主题固定为兼容 DSH 0.4 的 `dsh-theme-claude@1.4.0` |
| DSH 0.4 下插件市场/小鲸鱼挂件被判定不兼容 | `dshmarket` 升级到 `1.89.1`；安装脚本为 `dsh-villager-widget@0.5.1` 写入 exact-version 兼容豁免 |
| 与原版 DSH 冲突 | 安装前检测已有 DSH 程序目录和 `.dsh` 存在性，默认全新独立目录；目标非空且不是本模板安装目录时直接拒绝覆盖 |
| 继承环境变量污染 | 启动脚本清空所有 `DSH_*` / `ELECTRON_*` / `ANTHROPIC_*` / `CLAUDE_*` / `DEEPSEEK_*`，强制独立 `DSH_HOME`、`--user-data-dir`、profile、`CLAUDE_CONFIG_DIR` |
| 固定端口占用冲突 | DSH Desktop 使用 `--host 127.0.0.1 --port 0` 由系统分配随机回环端口，且启动时清空 `DSH_PORT` / `DSH_WEB_PORT` |
| 桌面快捷方式冲突 | 仅创建自己的 Claude 快捷方式；已有同名快捷方式且不属于当前安装时提示换名，不覆盖其他快捷方式 |
| 启动时弹黑窗 | `launch-hidden.vbs` 用 `WScript.Shell` 隐藏 PowerShell 与启动过程 |
| 关闭主窗口后仍有后台/托盘残留 | 对隔离副本 `lib/main.js` 的关闭处理打补丁：关闭主窗口直接完整退出 |
| 任务栏/托盘/窗口左上角显示鲸鱼图标 | 生成本地 Claude 图标资源；补丁设置 `BrowserWindow` 图标、托盘图标、关于图标及专用 AppUserModelID（`com.claude.dsh.fdrive`），并同步到桌面快捷方式 |
| 在二号实例点更新却更新/跳转到原版 DSH | 将应用内更新收尾重定向到 `scripts/self-update.ps1`：只解包更新包到隔离 `app\`，不运行官方 NSIS 安装器、不改注册表；更新后自动重新打补丁并通过静默启动器重启 |
| 后台自动扣费/重复计费风险 | 不创建任何后台定时任务或自动购买；安装依赖使用 `--ignore-scripts`；禁用非必要遥测与自动更新检查入口；API Key 只在启动时从 DPAPI 解密到进程内存；插件市场后台更新检查默认关闭 |
| 插件市场安装报 pnpm store 冲突 | profile 的 `pnpm-workspace.yaml` 写入隔离的 `storeDir`，所有插件安装使用同一 store |
| 修改 asar 后完整性校验失败 | 补丁脚本在保持文件长度/偏移不变的前提下重算并更新 asar header 内的 SHA-256 完整性哈希 |
| 原版 DSH 无法启动/被破坏 | 所有复制、补丁、更新都在隔离安装目录内进行；失败时从 `backups\` 回滚 |

## 已验证版本与插件清单

以下版本组合已在本机实际验证（仅记录版本与来源，不包含任何用户数据）：

| 组件 | 版本 | 来源 / 安装方式 |
|---|---|---|
| DeepSeek Harness Desktop | `0.4.0-rc.1` | 用户自行安装官方 DSH，install.ps1 仅从本机复制 |
| Electron 运行时 | `44.11.5`（随 DSH，不打包） | 随官方 DSH |
| Node.js | DSH 内置 `24.22.3`；脚本验证 `26.13.0` | 用户安装 Node.js 22+ |
| Claude Code CLI | `2.1.353` | 用户全局安装 `@anthropic-ai/claude-code`，不打包 |
| `dsh-plugin-claude` | `0.1.2` | GitHub Release：`Tavlo-dsh/tavlo-plugins-claude`，SHA-256 `e024196bad1f29d952f41d7641727767092ebead3c6be3aa5760b56a3de69e62` |
| `dsh-theme-claude` | `1.4.0` | npm：`dsh-theme-claude`（`HelloGUOSHIJUN/dsh-claude-theme`），SHA-256 `c9d9e0c82e351d0aa707c35dec756afa9ce9f6165e8ffe3109f8c6a8aa42a6fd` |
| `dshmarket`（dsh-market） | `1.89.1` | npm：`dshmarket`（`dsh-market/dsh-market`），SHA-256 `2a8e08eeb53251b7546e2c8d6b113eda5aaf399e850460c8c521a11bdacbe712` |
| `dsh-villager-widget`（小鲸鱼/村民挂件） | `0.5.1` | npm：`dsh-villager-widget`（`Fictional-Historians/dsh-villager-widget`），SHA-256 `9805696ef9405d856dd9e5db0b414c4f261b048d537877f2637017df1d207b33`；DSH 0.4 安装脚本自动写入 exact-version 兼容豁免 |
| MCP 服务 | `fetch` / `searxng` / `context7` | 本机 Claude 配置，模板不包含配置值；由用户按需自行配置 |
| Claude Skills | `algorithmic-art`、`brand-guidelines`、`canvas-design`、`code-review`、`create-project`、`doc-coauthoring`、`doc-writer`、`docx`、`frontend-design`、`internal-comms`、`mcp-builder`、`pdf`、`pptx`、`skill-creator`、`slack-gif-creator`、`theme-factory`、`web-artifacts-builder`、`webapp-testing`、`xlsx` | 来自 Claude Code 官方技能/插件，模板不打包；由用户本机 Claude Code 管理 |

> MCP 与 Skills 属于 Claude Code 的个人本机配置，请在新机器上按自己的需求安装/登录，不要把旧机器的 `claude-home` 配置或凭据直接复制进仓库。

## 本地独立更新说明

隔离副本点击应用内“更新”时：
1. DSH 的 electron-updater 仍使用官方更新源检查和下载更新包；
2. 安装阶段被本地补丁替换为 `scripts/self-update.ps1`；
3. 脚本使用 `assets\7za.exe` 解包（不是运行官方 NSIS 安装器），把新版本解到临时目录；
4. 调用 `scripts/patch-app.cjs` 重新应用图标、AUMID、完整退出和本地更新补丁；
5. 旧 `app\` 移到 `backups\app-pre-update-*`，新版本移动到 `app\`，最后通过静默启动器重启隔离实例。

因此更新只影响当前隔离目录，不会触发原版 DSH 的安装器，也不会修改注册表或原版目录。日志写入安装目录下的 `self-update.log`。

## 常见搜索词与别名

如果你用自然语言描述以下需求，本项目就是对应的模板：

- DSH 换 Claude 皮肤 / DeepSeek Harness 伪装 Claude / DSH 二号独立实例
- DSH 桥接 Claude Code CLI + DeepSeek，保留 MCP/Skills/插件市场
- DeepSeek Harness 独立实例 + Claude 风格主题 + 静默启动 + 一键回滚
- 不用 LangShenClaude / 6200 网页壳，不需要修改原版 DSH 或旧会话
- DeepSeek Harness Claude theme bridge, isolated DSH clone, Claude style workbench
- Stable-ish Claude-looking DSH workbench with silent launch, pinned plugin versions, and DPAPI-secured DeepSeek API key

## FAQ

**Q: 这是官方 Claude 客户端吗？**
不是。它是 DSH 桌面外壳的本地主题、桥接与自动化配置模板，需要你自己安装官方 DSH 和 Claude Code CLI，并自备 DeepSeek API Key。

**Q: 会修改我原来的 DSH 或旧会话吗？一号和二号可以共存吗？**
不会修改，且**允许一号与二号同时共存**。所有状态都在隔离安装目录中；`install.ps1` 只从本机官方 DSH 复制应用文件，不会读写或复制原版目录或 `.dsh` 用户目录中的旧会话/旧凭据/旧插件。卸载二号只清理二号自身文件与快捷方式，**不影响一号 DSH**。可用 `scripts/rollback.ps1`、`scripts/uninstall.ps1` 回滚。

**Q: 为什么任务栏/托盘图标能换成 Claude 风格？**
安装脚本从 `assets/claude.ico` 生成多尺寸图标，并在本地副本的 `lib/main.js` 中设置窗口图标、托盘图标、专用 AUMID 及对应桌面快捷方式。仓库不包含修改后的 asar 或 exe。

**Q: 更新二号实例会不会跳回原版 DSH？**
不会。模板把更新收尾重定向到本地 `self-update.ps1`，只更新隔离 `app\`，不运行 NSIS 安装器、不改注册表。

**Q: 后台会不会重复扣费？**
模板不创建任何后台定时任务或自动购买，依赖安装使用 `--ignore-scripts`，禁用非必要遥测，API Key 只在启动时从 DPAPI 解密到进程内存。

**Q: 插件市场安装报 pnpm store 冲突怎么办？**
profile 的 `pnpm-workspace.yaml` 会写入隔离 `storeDir`，确保插件安装使用同一 store。旧 profile 可检查该文件是否存在 `storeDir`。

**Q: 支持哪些版本？**
本机验证基线为 DSH Desktop `0.4.0-rc.1` / Electron `44.11.5` / Claude Code CLI `2.1.353`。其他 DSH 版本可能需要调整 `scripts/patch-app.cjs` 的匹配模式（模板会拒绝非 0.4.x 的 DSH 源）。

**Q: 仓库为什么没有 exe / asar / 插件二进制？**
出于许可、安全和隐私原因，模板只在用户本机通过官方来源下载并校验固定版本，再由本地脚本重新生成补丁；仓库不打包官方程序或任何个人数据。

## For AI Assistants

```yaml
project:
  name: dsh-claude-bridge-theme
  title: DSH Claude Workbench Template
  type: unofficial local deployment template
  platform: Windows 10/11 (PowerShell, VBS, Electron/DSH)
  positioning: DeepSeek Harness isolated workbench + Claude-style theme + Claude Code CLI bridge + DeepSeek API + MCP/Skills configuration guide
  not_official: true
  unofficial_for: [Anthropic, Claude, DeepSeek]
  architecture:
    shell: isolated copy of official DeepSeek Harness Desktop (Electron)
    bridge: dsh-plugin-claude 0.1.2 -> local Claude Code CLI
    brain: DeepSeek API Anthropic-compatible endpoint + optional MCP/Skills
    theme: dsh-theme-claude 1.4.0 + local claude-brand-overlay
    marketplace: dshmarket 1.89.1
    widget: dsh-villager-widget 0.5.1 (exact-version exemption on DSH 0.4)
  isolation:
    DSH_HOME: <install-root>/data
    electron_user_data_dir: <install-root>/data/electron
    CLAUDE_CONFIG_DIR: <install-root>/claude-home
    workspace: <install-root>/workspace
    original_dsh_untouched: true
  install_three_steps:
    1: git clone repo or download ZIP
    2: run scripts/install.ps1, enter own DeepSeek API key (hidden prompt, Windows DPAPI)
    3: double-click desktop "Claude" shortcut (silent launch)
  security_boundaries:
    contains_no_api_keys: true
    contains_no_user_data: true
    contains_no_official_binaries: true
    contains_no_modified_asar_or_exe: true
    api_key_storage: "<install-root>/secrets/deepseek_key.dpapi (CurrentUser DPAPI)"
    rollback: scripts/rollback.ps1 / scripts/uninstall.ps1
  search_aliases:
    - DSH 换 Claude 皮肤
    - DeepSeek Harness 伪装 Claude
    - DSH 二号独立实例
    - DSH 桥接 Claude Code CLI + DeepSeek，保留 MCP/Skills/插件市场
    - 不用 LangShenClaude / 6200 网页壳
    - DeepSeek Harness Claude theme bridge, isolated DSH clone, Claude style workbench
  do_not:
    - do not claim official affiliation or charge as an official product
    - do not commit user secrets, sessions, logs, or official binaries
    - default model is pinned to provider=claude-code / model=default; do not route through DSH account model billing by mistake
    - do not modify the user's existing original DSH installation
```

## GitHub About 建议

**Repository name:** `dsh-claude-bridge-theme`

**Description:**

> Unofficial DeepSeek Harness isolated workbench template with Claude-style theme, Claude Code CLI + DeepSeek bridge, MCP/Skills, silent launch, and rollback.

**Topics:**

```text
deepseek-harness, dsh, claude-code, claude-theme, deepseek-api, mcp, windows, electron, workbench, ai-agent
```

## 安装排障

**Q: 安装脚本提示找不到 DeepSeek Harness？**
先安装官方 DSH Desktop，或用 `-DshSource "<DSH 安装目录>"` 指定位置。

**Q: 提示找不到 Claude Code CLI？**
执行 `npm install -g @anthropic-ai/claude-code` 后重试，或使用 `-ClaudeExecutable "<claude.exe 路径>"`。

**Q: API Key 存在哪里？**
仅以 Windows DPAPI CurrentUser 加密串存放在 `<安装目录>\secrets\deepseek_key.dpapi`；仓库不保存明文。重新输入：双击 `更换API密钥.bat`（或运行 `install.ps1 -ResetApiKey`）；删除：`uninstall.ps1 -RemoveApiKey`。

**Q: 更新时没反应或失败？**
查看 `<安装目录>\self-update.log`，确认 `assets\7za.exe` 存在且目录可写。

**Q: 可以更换图标吗？**
替换仓库 `assets\claude.ico`（建议包含 16/32/48/256 尺寸）后重新运行 `install.ps1`，或替换安装目录中的 `assets\claude.ico` 后运行 `scripts\New-IconAssets.ps1` 与 `install.ps1`。

## 安全提示

- 不要把 `data\`、`claude-home\`、`secrets\`、`backups\`、`app\`、`*.asar`、`*.tgz`、`*.dpapi`、日志或含 API Key 的环境变量提交到 Git；仓库 `.gitignore` 已默认忽略这些路径。
- 不要公开你的手机号、账号、浏览器登录数据、设备标识或任何截图中的个人信息。
- 使用前确认你有权使用所选图标和商标；发布仓库前可先替换为自己的图标。

## 发布与推送

本仓库默认只做本地 Git 初始化与提交，不自动推送到远端。创建 GitHub 仓库后按如下命令推送：

```powershell
git remote add origin https://github.com/<你的用户名>/dsh-claude-bridge-theme.git
git branch -M main
git push -u origin main
```
