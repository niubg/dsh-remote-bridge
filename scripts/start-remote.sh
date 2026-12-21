#!/usr/bin/env bash
# 恢复手机远程访问：拉起 Tailscale 守护进程 + 重配 serve（插件本身在 Harness 重启后自动生效）
# 用法：./scripts/start-remote.sh
set -u
echo '— ① 拉起 tailscaled 守护进程（用户态，无需 sudo） —'
launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/dev.niubinggang.tailscaled-userspace" 2>/dev/null \
  || launchctl kickstart -k "gui/$(id -u)/dev.niubinggang.tailscaled-userspace" 2>/dev/null \
  || { echo '  ⚠️ LaunchAgent 不存在，重新创建'; mkdir -p "$HOME/.tailscale"
       cat > "$HOME/Library/LaunchAgents/dev.niubinggang.tailscaled-userspace.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>dev.niubinggang.tailscaled-userspace</string>
  <key>ProgramArguments</key><array>
    <string>/opt/homebrew/opt/tailscale/bin/tailscaled</string>
    <string>--tun=userspace-networking</string>
    <string>--statedir=/Users/niubinggang/.tailscale</string>
    <string>--socket=/Users/niubinggang/.tailscale/tailscaled.sock</string>
    <string>--outbound-http-proxy-listen=127.0.0.1:1056</string>
  </array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>StandardOutPath</key><string>/Users/niubinggang/.tailscale/tailscaled.log</string>
  <key>StandardErrorPath</key><string>/Users/niubinggang/.tailscale/tailscaled.log</string>
</dict></plist>
PLIST
       launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/dev.niubinggang.tailscaled-userspace.plist"; }
for _ in $(seq 1 10); do [ -S "$HOME/.tailscale/tailscaled.sock" ] && break; sleep 1; done
echo '— ② 等待守护进程就绪（登录态从 statedir 恢复，最多 30 秒） —'
TS_BIN=/opt/homebrew/bin/tailscale
READY=0
for _ in $(seq 1 30); do
  ST=$("$TS_BIN" --socket="$HOME/.tailscale/tailscaled.sock" status --json 2>/dev/null | grep -o '"BackendState": *"[^"]*"')
  echo "$ST" | grep -q Running && { READY=1; echo "  ✓ $ST"; break; }
  sleep 1
done
[ "$READY" -eq 1 ] || { echo '  ✗ 未就绪，检查 ~/.tailscale/tailscaled.log'; exit 1; }
echo '— ③ 重新配置 serve（如果之前被清掉） —'
"$TS_BIN" --socket="$HOME/.tailscale/tailscaled.sock" serve status 2>/dev/null | grep -q 'proxy' \
  || "$TS_BIN" --socket="$HOME/.tailscale/tailscaled.sock" serve --bg 127.0.0.1:46084 2>&1 | head -3
echo '— ③ 状态 —'
/opt/homebrew/bin/tailscale --socket="$HOME/.tailscale/tailscaled.sock" status 2>&1 | head -2
echo '✅ 已恢复：手机开 https://niubinggangs-macbook-pro.tail0836ba.ts.net（cookie 十年有效，通常无需重扫码）'
