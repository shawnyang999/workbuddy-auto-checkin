#!/usr/bin/env bash
# 公共环境与工具探测 —— 被 checkin.sh / login.sh / doctor.sh source
# 设计目标：跨机器、跨 AI 工具。不写死任何用户目录、用户名或版本号。
# 用法：在本文件所在目录的上级，脚本通过 SCRIPT_DIR 相对路径 source 本文件。

# 可配置项：全部支持环境变量覆盖，未设置时用默认值
WB_SESSION="${WB_CHECKIN_SESSION:-buddy-checkin}"          # agent-browser 会话名
WB_SITE="${WB_CHECKIN_SITE:-https://www.codebuddy.cn}"     # 已登录的网页版站点
WB_ENDPOINT="${WB_CHECKIN_ENDPOINT:-/billing/meter/daily-checkin}"  # 签到接口相对路径

# 找一个"能真正执行代码"的 node，并把它的目录前置到 PATH。
# agent-browser 内部会 spawn node 子进程，PATH 上的 node 若损坏会静默失败。
# 探测顺序：PATH → WorkBuddy/CodeBuddy 托管目录（版本用通配符，不写死）→ 常见系统路径。
wb_setup_node() {
  local n=""
  if command -v node >/dev/null 2>&1 && node -e "process.exit(0)" >/dev/null 2>&1; then
    n="$(command -v node)"
  else
    local p
    for p in \
      "$HOME/.workbuddy/binaries/node/versions/"*/node \
      "$HOME/.workbuddy/binaries/node/versions/"*/node.exe \
      "$HOME/.codebuddy/binaries/node/versions/"*/node \
      "$HOME/.codebuddy/binaries/node/versions/"*/node.exe \
      "/usr/local/bin/node" "/usr/bin/node"; do
      if [ -f "$p" ] && "$p" -e "process.exit(0)" >/dev/null 2>&1; then n="$p"; break; fi
    done
  fi
  if [ -n "$n" ]; then
    export PATH="$(dirname "$n"):$PATH"
    WB_NODE="$n"
    return 0
  fi
  return 1
}

# 确认 agent-browser 可用
wb_require_ab() {
  command -v agent-browser >/dev/null 2>&1
}

# 清理僵死的会话锁文件。
# 症状：命令报 os error 10060（"命令到达 daemon 但无响应"）—— daemon 死了但锁残留。
# 这些是 agent-browser 的运行状态文件，不是用户个人文件，可安全删除。
wb_clear_stale_locks() {
  rm -f "$HOME/.agent-browser/${WB_SESSION}.lock" \
        "$HOME/.agent-browser/${WB_SESSION}.target" 2>/dev/null || true
}

# 统一封装 agent-browser 调用，固定会话名
ab() { agent-browser --session "$WB_SESSION" "$@"; }
