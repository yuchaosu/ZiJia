#!/bin/zsh
# 在 Mac mini 上运行：编译 release 版并注册为开机自启服务
# 用法：ZIJIA_ADMIN_TOKEN=自己定一个长口令 ./deploy/install.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
: "${ZIJIA_ADMIN_TOKEN:?请先设置 ZIJIA_ADMIN_TOKEN}"
# 有完整 Xcode 就用它；没有就用命令行工具（xcode-select --install）
if [[ -z "${DEVELOPER_DIR:-}" && -d /Applications/Xcode.app ]]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
command -v swift >/dev/null || { echo "没有 swift，先运行 xcode-select --install"; exit 1; }

(cd "$ROOT/Server" && swift build -c release)
mkdir -p "$ROOT/Server/data"

PLIST="$HOME/Library/LaunchAgents/com.ycsu.zijiaserver.plist"
sed -e "s#__ROOT__#$ROOT#g" -e "s#__ADMIN__#$ZIJIA_ADMIN_TOKEN#g" "$ROOT/deploy/com.ycsu.zijiaserver.plist" > "$PLIST"
chmod 600 "$PLIST"
launchctl bootout "gui/$(id -u)/com.ycsu.zijiaserver" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"
sleep 2
curl -fsS http://localhost:8787/api/v1/health >/dev/null && echo "✅ 服务已启动" || echo "❌ 没起来，看 $ROOT/Server/data/server.log"
TS=/Applications/Tailscale.app/Contents/MacOS/Tailscale
if [[ -x $TS ]]; then
  echo "手机 App 里填：http://$($TS ip -4 | head -1):8787"
else
  echo "局域网地址：http://$(ipconfig getifaddr en0 2>/dev/null || echo localhost):8787"
fi
