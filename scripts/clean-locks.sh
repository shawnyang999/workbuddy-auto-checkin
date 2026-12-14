#!/usr/bin/env bash
# 清理僵死的 agent-browser 会话锁文件。
# 症状：命令报 os error 10060 / "命令到达 daemon 但无响应"。
# 这些是工具的运行状态文件，不是用户个人文件，可安全删除。

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

wb_clear_stale_locks
echo "已清理会话 '$WB_SESSION' 的锁文件。若仍有守护进程残留，可执行: agent-browser --session '$WB_SESSION' close"
