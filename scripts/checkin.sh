#!/usr/bin/env bash
# WorkBuddy / CodeBuddy 每日签到（接口直签）—— 跨机器/跨工具通用版
# 在已登录的 codebuddy.cn 页面内调用签到接口，输出：
#   RESULT: <原始返回>
#   SUMMARY: SUCCESS | ALREADY | NEED_LOGIN | ERROR
# 会话用固定名 + --restore，登录态跨天持久化。脚本自定位，不依赖调用时的工作目录。

set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

if ! wb_setup_node; then
  echo "RESULT: ERROR :: 未找到可用的 Node.js（需 >=18）"
  echo "SUMMARY: ERROR"
  exit 0
fi
if ! wb_require_ab; then
  echo "RESULT: ERROR :: 未安装 agent-browser（npm install -g agent-browser && agent-browser install）"
  echo "SUMMARY: ERROR"
  exit 0
fi

# 打开页面。若遇僵死锁（os error 10060），自动清锁重试一次。
open_page() {
  local out
  out="$(ab --restore open "$WB_SITE" 2>&1)"
  if printf '%s' "$out" | grep -q 'os error 10060'; then
    wb_clear_stale_locks
    out="$(ab --restore open "$WB_SITE" 2>&1)"
  fi
  printf '%s' "$out"
}
open_page >/dev/null 2>&1
ab wait --load load >/dev/null 2>&1 || true

# 在页面上下文调用签到接口。接口路径来自变量；JS 里直接打状态标记，避免 bash 处理 JSON 转义。
# 注意：heredoc 不加引号，让 $WB_ENDPOINT 展开；JS 中不要出现 $ 符号。
RESULT=$(ab eval --stdin <<EOF 2>&1
(async () => {
  try {
    const r = await fetch('${WB_ENDPOINT}', {
      method: 'POST',
      credentials: 'include',
      headers: { 'Content-Type': 'application/json' }
    });
    const t = await r.text();
    if (r.status === 401 || r.status === 403 ||
        t.indexOf('invalid_token') >= 0 || t.indexOf('登录态已失效') >= 0 ||
        t.indexOf('请重新登录') >= 0) {
      return 'NEED_LOGIN :: HTTP ' + r.status + ' :: ' + t;
    }
    if (/\"code\"\s*:\s*0/.test(t)) return 'SUCCESS :: ' + t;
    if (t.indexOf('10001') >= 0 || t.indexOf('今天已签') >= 0 || t.indexOf('already') >= 0) {
      return 'ALREADY :: ' + t;
    }
    return 'ERROR :: HTTP ' + r.status + ' :: ' + t;
  } catch (e) {
    return 'ERROR :: EXCEPTION ' + String(e);
  }
})()
EOF
)

# 清理浏览器（失败路径也关，避免僵尸进程）
ab close >/dev/null 2>&1 || true

printf 'RESULT: %s\n' "$RESULT"

# 判读：只匹配纯 ASCII 标记，不受 JSON 转义干扰
if printf '%s' "$RESULT" | grep -q 'SUCCESS'; then
  printf 'SUMMARY: SUCCESS\n'
elif printf '%s' "$RESULT" | grep -q 'ALREADY'; then
  printf 'SUMMARY: ALREADY\n'
elif printf '%s' "$RESULT" | grep -q 'NEED_LOGIN'; then
  printf 'SUMMARY: NEED_LOGIN\n'
else
  printf 'SUMMARY: ERROR\n'
fi
