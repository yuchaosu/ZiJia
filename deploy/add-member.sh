#!/bin/zsh
# 创建家庭成员，打印令牌（只显示这一次，填进 App 设置页）
# 用法：ZIJIA_ADMIN_TOKEN=... ./deploy/add-member.sh 名字 chef,diner [http://localhost:8787]
set -euo pipefail
: "${ZIJIA_ADMIN_TOKEN:?请先设置 ZIJIA_ADMIN_TOKEN}"
NAME="$1"; ROLES="$2"; URL="${3:-http://localhost:8787}"
ROLES_JSON=$(echo "$ROLES" | tr ',' '\n' | sed 's/.*/"&"/' | paste -sd, -)
curl -fsS -X POST "$URL/api/v1/members" \
  -H "X-ZiJia-Admin: $ZIJIA_ADMIN_TOKEN" -H "Content-Type: application/json" \
  -d "{\"name\":\"$NAME\",\"roles\":[$ROLES_JSON]}"
echo
