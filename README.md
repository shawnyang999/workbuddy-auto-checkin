# WorkBuddy 自动签到积分

自动领取 WorkBuddy / CodeBuddy 每日签到积分（Buddy 加油站）的 AI Agent 技能。**跨机器、跨 AI 工具通用**：只要能执行 shell 命令、能展示二维码图片给本人扫码，就能用。

原理：用 [agent-browser](https://github.com/vercel-labs/agent-browser) 打开已登录的 `codebuddy.cn`，在页面内调用签到接口 `POST /billing/meter/daily-checkin`（接口直签，不模拟点击界面）。登录态用固定会话 + `--restore` 持久化到磁盘，跨天自动恢复。

---

## ⚠️ 使用前必读

- 本工具**仅供本人账号**每日领一次正常福利，**不得**用于多账号批量签到。
- 签到接口来自社区实测教程，非官方公开承诺接口；社区有"官方禁止脚本刷分"的说法，客户端升级后接口也可能失效。使用风险自负。
- 技能包内**不含任何账号或凭据**，登录态只存在本机 `~/.agent-browser/`。
- 登录态约 8 天过期，过期后按提示重新扫码即可。

---

## 安装

### 1. 安装依赖（换电脑时装一次）

- **Node.js ≥ 18**：官网安装包、nvm、或 AI 工具自带的托管 Node 都行。脚本会自动探测 PATH 和常见托管目录。
- **agent-browser**：
  ```bash
  npm install -g agent-browser
  agent-browser install
  ```

### 2. 把技能装到你的 AI 工具

把本目录整个复制/克隆到你的 AI 工具技能目录，例如：

| AI 工具 | 技能目录 |
|---|---|
| WorkBuddy / CodeBuddy | `~/.workbuddy/skills/workbuddy-auto-checkin` 或 `~/.codebuddy/skills/workbuddy-auto-checkin` |
| Claude Code | `~/.claude/skills/workbuddy-auto-checkin` |
| 其它兼容 Agent Skills 的工具 | 该工具规定的 skills 目录 |

> 目录名可改，脚本不依赖自身路径名称（用相对定位）。

### 3. 环境自检

```bash
bash scripts/doctor.sh
```

逐项检查 bash / Node / npm / agent-browser / 网络 / 登录态。

---

## 使用

直接对你的 AI 工具说人话即可，例如：
- "帮我签到领积分" → 工具加载本技能，跑 `scripts/checkin.sh`
- "检查今天签没签" → 同上，看 SUMMARY
- "签到登录过期了" → 跑 `scripts/login.sh` 引导扫码

也可手动执行：

```bash
bash scripts/checkin.sh   # 签到
bash scripts/login.sh     # 首次/过期重新扫码登录
bash scripts/clean-locks.sh  # 卡住时清锁
bash scripts/doctor.sh    # 环境自检
```

### SUMMARY 判读

| 值 | 含义 |
|---|---|
| `SUCCESS` | 签到成功（RESULT 里有积分和连续天数） |
| `ALREADY` | 今天已签，不重复加分 |
| `NEED_LOGIN` | 登录态失效，需重新扫码 |
| `ERROR` | 异常，看 RESULT 排查 |

---

## 配置每日定时

不依赖特定工具，三选一：

- **AI 工具自带定时任务**：让它每天 09:00 跑 `scripts/checkin.sh` 并按 SUMMARY 汇报。
- **cron（Linux/macOS/WSL）**：
  ```cron
  0 9 * * * /bin/bash "/绝对路径/workbuddy-auto-checkin/scripts/checkin.sh" >> /绝对路径/checkin.log 2>&1
  ```
- **Windows 任务计划程序**：每天 09:00 启动 `bash.exe`（Git Bash），参数为 `scripts/checkin.sh` 绝对路径。

---

## 目录结构

```
workbuddy-auto-checkin/
├── SKILL.md              # 给 AI 工具读的技能说明
├── README.md             # 本文件
├── LICENSE               # MIT
├── .gitignore
└── scripts/
    ├── common.sh         # 公共探测：Node/会话/锁清理
    ├── checkin.sh        # 签到（核心）
    ├── login.sh          # 扫码登录引导
    ├── doctor.sh         # 环境自检
    └── clean-locks.sh    # 清僵死锁
```

## 环境变量

| 变量 | 默认值 | 说明 |
|---|---|---|
| `WB_CHECKIN_SESSION` | `buddy-checkin` | 会话名（登录态缓存键） |
| `WB_CHECKIN_SITE` | `https://www.codebuddy.cn` | 网页版站点 |
| `WB_CHECKIN_ENDPOINT` | `/billing/meter/daily-checkin` | 签到接口 |
| `WB_CHECKIN_OUT` | `.` | 二维码截图目录 |

官方改域名/接口时覆盖 `WB_CHECKIN_SITE` / `WB_CHECKIN_ENDPOINT` 即可，无需改代码。

## License

MIT
