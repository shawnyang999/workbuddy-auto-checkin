#!/usr/bin/env bash
# 环境自检 —— 换新电脑/新 AI 工具时先跑这个，逐项告诉你缺什么、怎么补。
# 用法: bash scripts/doctor.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

echo "=== WorkBuddy 自动签到 · 环境自检 ==="
echo

# 1. bash
echo "[1/6] bash: OK ($(bash --version | head -1))"

# 2. node
if wb_setup_node; then
  echo "[2/6] Node.js: OK ($WB_NODE, $($WB_NODE --version))"
else
  echo "[2/6] Node.js: 缺失 —— 需 Node >=18。装好后重试。"
fi

# 3. npm
if command -v npm >/dev/null 2>&1; then
  echo "[3/6] npm: OK ($(npm --version))"
else
  echo "[3/6] npm: 缺失 —— agent-browser 需要它安装。"
fi

# 4. agent-browser
if wb_require_ab; then
  echo "[4/6] agent-browser: OK ($(agent-browser --version 2>&1 | head -1))"
else
  echo "[4/6] agent-browser: 缺失 —— 运行: npm install -g agent-browser && agent-browser install"
fi

# 5. 网络连通性
if curl -sS -m 12 -o /dev/null "$WB_SITE" 2>/dev/null; then
  echo "[5/6] 网络($WB_SITE): OK"
else
  echo "[5/6] 网络($WB_SITE): 不通 —— 若在沙箱内，请给命令开非沙箱/联网权限。"
fi

# 6. 登录态
STATE="$HOME/.agent-browser/sessions/${WB_SESSION}-${WB_SESSION}.json"
if [ -f "$STATE" ]; then
  echo "[6/6] 登录态: 发现缓存 ($STATE)，有效性以实际签到返回为准。"
else
  echo "[6/6] 登录态: 未发现 —— 首次需运行 login.sh 扫码登录一次。"
fi

echo
echo "=== 自检完成 ==="
echo "若第 2/4 项缺失，先安装依赖；若第 6 项缺失，运行: bash scripts/login.sh"
echo "若签到报 os error 10060，运行: bash scripts/clean-locks.sh"
