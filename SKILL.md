---
name: workbuddy-auto-checkin
description: 自动领取 WorkBuddy / CodeBuddy 每日签到积分（Buddy 加油站），跨机器、跨 AI 工具通用。通过已登录的 codebuddy.cn 网页登录态，在浏览器页面内调用签到接口 POST /billing/meter/daily-checkin 实现"接口直签"，不模拟点击界面。用于"签到领积分""帮我签到""检查今天签没签""配置每日自动签到""签到失败了/登录过期了""换新电脑怎么配置签到"等场景。仅供本人账号使用。
agent_created: true
---

# WorkBuddy 自动签到积分（接口直签 · 通用版）

## 概述

本技能用 `agent-browser` 打开已登录的 `codebuddy.cn`，在**页面上下文内**用 `eval` 调用签到接口领取每日积分，而非模拟点击客户端界面（界面点击在窗口最小化/客户端升级后易失效）。

**跨机器、跨 AI 工具设计**：脚本用相对路径自定位、Node 自动探测、配置全部走环境变量，不含任何写死的用户目录或版本号。只要目标 AI 工具能执行 shell 命令并能展示文件（用于扫码），就能用本技能。

收益规则（以客户端实际显示为准）：每日约 +100 积分，连续签到第 7 天额外约 +1000；签到积分有效期约 90 天。当天重复签到不会重复加分，可放心重跑。

> ⚠️ **风险与使用边界（必须让用户知情）**
> - 该接口来自社区实测教程，非公开承诺接口，客户端升级后可能失效。
> - 社区有"官方禁止用脚本/插件刷分"的说法；本技能只用于**本人账号每日领一次正常福利**，不得用于多账号批量签到，账号风险由用户自行承担。
> - 登录态约 8 天失效，失效后需用户重新扫码。
> - 技能包内不得存放任何账号/凭据信息。

## 依赖（换电脑时装一次）

1. **Node.js ≥ 18**（agent-browser 依赖）。装法任选：官网安装包 / `nvm` / AI 工具自带托管 Node 均可；脚本会自动探测 PATH 与常见托管目录。
2. **agent-browser**：
   ```bash
   npm install -g agent-browser
   agent-browser install        # 下载 Chromium
   ```
3. **curl**（仅 doctor.sh 自检用，非必需）。

## 环境变量（可选，全部有默认值）

| 变量 | 默认 | 用途 |
|---|---|---|
| `WB_CHECKIN_SESSION` | `buddy-checkin` | agent-browser 会话名（登录态缓存键） |
| `WB_CHECKIN_SITE` | `https://www.codebuddy.cn` | 已登录的网页版站点 |
| `WB_CHECKIN_ENDPOINT` | `/billing/meter/daily-checkin` | 签到接口相对路径 |
| `WB_CHECKIN_OUT` | `.` | login.sh 二维码截图输出目录 |

一般无需设置；仅当官方改了域名/接口时覆盖 `WB_CHECKIN_SITE` / `WB_CHECKIN_ENDPOINT`。

## 使用流程

脚本路径用**相对本技能目录**表示：`<skill>/scripts/xxx.sh`。执行前把 `<skill>` 替换为本技能实际安装路径（任何 shell 都支持绝对路径或 cd 到技能目录后用相对路径）。

### 0. 环境自检（换电脑第一步）

```bash
bash "<skill>/scripts/doctor.sh"
```

逐项检查 bash / Node / npm / agent-browser / 网络 / 登录态，缺什么会明确告诉你怎么补。

### 1. 首次登录 / 登录态过期

先跑签到脚本探登录态。若返回 `SUMMARY: NEED_LOGIN`，说明登录态失效，走登录：

```bash
bash "<skill>/scripts/login.sh" "<可选：二维码输出目录>"
```

- 脚本会打开网页版、打印页面快照、并尽量把二维码截图存成 `checkin-qrcode.png`。
- 用你所在 AI 工具的文件展示能力把二维码给用户看（或直接打开截图文件）；让用户本人用微信扫码并在手机确认。
- 二维码几分钟就过期，过期就重跑 login.sh 刷新。
- 用户扫码成功后执行（**close 会自动把登录态持久化到磁盘**）：
  ```bash
  agent-browser --session buddy-checkin close
  ```
- 首次务必再手动签一次验证（见下），确认 `SUMMARY: SUCCESS` 或 `ALREADY`。

### 2. 执行签到（核心）

```bash
bash "<skill>/scripts/checkin.sh"
```

输出两行：
- `RESULT: ...` —— 接口原始返回
- `SUMMARY: SUCCESS | ALREADY | NEED_LOGIN | ERROR` —— 判读结果

脚本内置：Node 探测、僵死锁自动清理重试、失败路径关闭浏览器。

### 3. 结果判读与汇报

| SUMMARY | 含义 | 动作 |
|---|---|---|
| `SUCCESS` | 签到成功 | 从 RESULT 读出积分与连续天数，汇报；第 7 天提示额外奖励 |
| `ALREADY` | 今天已签 | 汇报"今天已领过，不重复加分" |
| `NEED_LOGIN` | 登录态失效 | **明确提醒用户重新扫码登录**（走第 1 步），不要静默失败 |
| `ERROR` | 其它异常 | 报告 RESULT 便于排查，可能是接口变动或网络问题 |

### 4. 卡住时清锁

命令报 `os error 10060` / "到达 daemon 但无响应"时：

```bash
bash "<skill>/scripts/clean-locks.sh"
```

## 每日定时自动签到（三种方式，任选其一）

定时部分不依赖任何特定 AI 工具，按你的环境选：

**A. AI 工具的定时任务（WorkBuddy / CodeBuddy 等自带调度）** —— 让 AI 建一条每日任务，prompt：
> 每天运行签到脚本 `<skill>/scripts/checkin.sh`，读取输出的 SUMMARY：SUCCESS 汇报积分，ALREADY 说明今天已签，NEED_LOGIN 提醒重新扫码，ERROR 报告原文。仅供本人账号。

建议时间每天 09:00（Asia/Shanghai）。

**B. Linux / macOS / WSL 的 cron**
```cron
0 9 * * * /bin/bash "/absolute/path/to/workbuddy-auto-checkin/scripts/checkin.sh" >> /absolute/path/to/checkin.log 2>&1
```

**C. Windows 任务计划程序**
用"创建基本任务"→ 每天 09:00 → 操作选"启动程序"，程序填 `bash.exe`（Git Bash 的，如 `C:\Program Files\Git\bin\bash.exe`），参数填签到脚本绝对路径。

> 维护提示：电脑彻底关机或调度进程退出时任务不执行（锁屏不影响）；登录态约 8 天过期需重扫一次。
