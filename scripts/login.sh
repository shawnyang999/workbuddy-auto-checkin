#!/usr/bin/env bash
# 首次登录 / 登录态过期时重新扫码登录 —— 跨机器/跨工具通用版
# 打开 codebuddy.cn 网页版，输出页面快照与二维码截图路径，供 AI 工具展示给用户扫码。
# 用户扫码成功后，登录态由 --restore 自动持久化到磁盘（无需手动 state save）。
# 脚本自定位，不依赖调用时的工作目录。

set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# 截图输出目录：优先用第一个参数，否则用环境变量，否则当前目录
OUT_DIR="${1:-${WB_CHECKIN_OUT:-.}}"
mkdir -p "$OUT_DIR" 2>/dev/null || true

if ! wb_setup_node; then echo "未找到可用的 Node.js（需 >=18）" >&2; exit 1; fi
if ! wb_require_ab; then echo "未安装 agent-browser" >&2; exit 1; fi

open_page() {
  local out
  out="$(ab --restore open "$WB_SITE" 2>&1)"
  if printf '%s' "$out" | grep -q 'os error 10060'; then
    wb_clear_stale_locks
    out="$(ab --restore open "$WB_SITE" 2>&1)"
  fi
  printf '%s' "$out"
}
open_page
ab wait --load load >/dev/null 2>&1 || true

echo "===== SNAPSHOT ====="
ab snapshot -i 2>&1

# 尝试直接截二维码给 AI 工具展示（路径含空格也能用）
SHOT="$OUT_DIR/checkin-qrcode.png"
if ab screenshot "$SHOT" >/dev/null 2>&1; then
  echo "===== QRCODE_SCREENSHOT: $SHOT ====="
fi

# 不要 close：保持浏览器打开，等用户扫码。
# 用户扫码成功后，由 AI 工具执行：agent-browser --session "$WB_SESSION" close
# close 会把登录态自动持久化到磁盘；下次 checkin.sh 用 --restore 恢复。
echo "===== HINT ====="
echo "扫码成功后执行: agent-browser --session '$WB_SESSION' close"
