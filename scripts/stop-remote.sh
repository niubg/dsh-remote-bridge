#!/usr/bin/env bash
# 彻底下线手机远程访问：清 serve 入口 + 停 Tailscale 守护进程。
# （插件保持安装不动：其转发器虽还在监听，但 DSH 栅栏 + 无上游使其无害）
# 用法：./scripts/stop-remote.sh    恢复：./scripts/start-remote.sh
set -u
TS=/opt/homebrew/bin/tailscale
SOCK="$HOME/.tailscale/tailscaled.sock"

echo '— ① 清掉 tailscale serve/funnel 入口 —'
if [ -S "$SOCK" ]; then
  "$TS" --socket="$SOCK" serve reset 2>/dev/null && echo '  ✓ serve/funnel 已清空'
else
  echo '  （守护进程未运行，跳过）'
fi

echo '— ② 停掉 tailscaled 守护进程 —'
if launchctl bootout "gui/$(id -u)/dev.niubinggang.tailscaled-userspace" 2>/dev/null; then
  echo '  ✓ tailscaled 已停止（登录态/证书保留在 ~/.tailscale，恢复即用）'
else
  echo '  （本来就没在运行）'
fi

echo '✅ 已彻底下线：手机将无法访问（ts.net 无解析后端）。'
echo '   恢复：./scripts/start-remote.sh   （提示：插件页里的 remote-bridge 开关只管转发器，管不到 tailscale）'
