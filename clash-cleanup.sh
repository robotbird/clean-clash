#!/usr/bin/env bash
# ============================================================
# clash-cleanup.sh  ——  彻底清理 Clash Verge 残留(根治版)
# 处理: 系统代理 + TUN 路由劫持 + DNS 残留 + service 自动重启
# 根治: 禁用 clash-verge-service(它用 KeepAlive 不断拉起 mihomo)
# 目标: 停用 Clash 后稳定直连上网, 公司 VPN(MotionPro)可正常登录
# 用法: sudo bash ~/scripts/clash-cleanup.sh
# ============================================================
set -u

if [[ -t 1 ]]; then
    G=$'\033[32m'; Y=$'\033[33m'; R=$'\033[31m'; C=$'\033[36m'; B=$'\033[1m'; N=$'\033[0m'
else
    G=""; Y=""; R=""; C=""; B=""; N=""
fi
ok()   { printf "%s[ OK ]%s %s\n" "$G" "$N" "$*"; }
info() { printf "%s[INFO]%s %s\n" "$C" "$N" "$*"; }
warn() { printf "%s[WARN]%s %s\n" "$Y" "$N" "$*"; }
fail() { printf "%s[FAIL]%s %s\n" "$R" "$N" "$*"; }
step() { printf "\n%s===> %s %s%s\n" "$B$C" "$1" "$2" "$N"; }

if [[ ${EUID:-$(id -u)} -ne 0 ]]; then
    fail "需要管理员权限, 请用:  sudo bash ~/scripts/clash-cleanup.sh"
    exit 1
fi

SVC_LABEL="io.github.clash-verge-rev.clash-verge-rev.service"
SVC_PLIST="/Library/LaunchDaemons/${SVC_LABEL}.plist"
SERVICES=$(networksetup -listallnetworkservices 2>/dev/null | tail -n +2)

echo "${B}Clash Verge 彻底清理(根治版: 代理 + TUN + DNS + service)${N}"
echo "本次会 ${Y}禁用 clash-verge-service${N}(它一直在后台自动重启 mihomo, 是 VPN 反复断的根源)"
echo

# ---------- 1. 修 DNS ----------
step "1/8" "修复所有网络服务 DNS(防止断网)"
while IFS= read -r svc; do
    [[ -z "$svc" || "$svc" == \** ]] && continue
    if [[ "$svc" == "Wi-Fi" ]]; then
        networksetup -setdnsservers "$svc" 223.5.5.5 114.114.114.114
    else
        networksetup -setdnsservers "$svc" empty
    fi
done <<< "$SERVICES"
ok "DNS 已设置(Wi-Fi=公共 DNS, 其余清空)"

# ---------- 2. 关闭系统代理 ----------
step "2/8" "关闭系统代理(HTTP/HTTPS/SOCKS/PAC)"
while IFS= read -r svc; do
    [[ -z "$svc" || "$svc" == \** ]] && continue
    networksetup -setwebproxystate           "$svc" off 2>/dev/null
    networksetup -setsecurewebproxystate     "$svc" off 2>/dev/null
    networksetup -setsocksfirewallproxystate "$svc" off 2>/dev/null
    networksetup -setautoproxystate          "$svc" off 2>/dev/null
done <<< "$SERVICES"
ok "系统代理已全部关闭"

# ---------- 3. 退出 Clash Verge App ----------
step "3/8" "退出 Clash Verge 应用"
osascript -e 'tell application "Clash Verge" to quit' 2>/dev/null || true
sleep 3
pgrep -f "Clash Verge.app/Contents/MacOS/clash-verge" >/dev/null 2>&1 \
    && warn "应用仍在运行" || ok "Clash Verge 已退出"

# ---------- 4. 根治: 禁用 clash-verge-service ----------
step "4/8" "禁用 clash-verge-service(根治: 阻止它自动重启 mihomo)"
if [[ -f "$SVC_PLIST" ]]; then
    launchctl bootout system "$SVC_PLIST" 2>/dev/null \
        || launchctl bootout system/"$SVC_LABEL" 2>/dev/null || true
    launchctl disable system/"$SVC_LABEL" 2>/dev/null || true
    sleep 2
    if pgrep -f clash-verge-service >/dev/null 2>&1; then
        warn "service 仍在运行, 将强制结束"
        pkill -9 -f clash-verge-service 2>/dev/null; sleep 1
    fi
    pgrep -f clash-verge-service >/dev/null 2>&1 \
        && fail "service 未能停止(建议重启电脑)" \
        || ok "clash-verge-service 已停止并禁用(开机不再自启)"
else
    info "未发现 service plist, 跳过"
fi

# ---------- 5. 停止 mihomo + 清 TUN 路由 ----------
step "5/8" "停止 verge-mihomo 内核 + 清除 TUN 劫持路由"
pkill -f verge-mihomo 2>/dev/null; sleep 2
pkill -9 -f verge-mihomo 2>/dev/null; sleep 1
pgrep -f verge-mihomo >/dev/null 2>&1 && fail "verge-mihomo 仍在运行" || ok "verge-mihomo 已停止"
for r in 1 2/7 4/6 8/5 16/4 32/3 64/2 128.0/1 198.18.0.0/16; do
    route delete "$r" >/dev/null 2>&1
done
if netstat -rn -f inet 2>/dev/null | grep -q "198.18"; then
    warn "仍有 198.18 残留路由, 建议重启电脑"
else
    ok "TUN 劫持路由已清除"
fi

# ---------- 6. 刷新 DNS ----------
step "6/8" "刷新 DNS 缓存"
dscacheutil -flushcache 2>/dev/null
killall -HUP mDNSResponder 2>/dev/null
ok "DNS 缓存已刷新"

# ---------- 7. 验证 ----------
step "7/8" "验证"
echo
printf "  clash-verge-service : "; pgrep -f clash-verge-service >/dev/null 2>&1 && fail "仍在运行" || ok "已停止"
printf "  verge-mihomo        : "; pgrep -f verge-mihomo >/dev/null 2>&1 && fail "仍在运行" || ok "已停止"
printf "  TUN 劫持(198.18)   : "; netstat -rn -f inet 2>/dev/null | grep -q "198.18" && fail "仍有残留" || ok "已清除"
printf "  默认路由            : "; netstat -rn -f inet 2>/dev/null | awk '/^default/{print $3" via "$2; exit}'
printf "  ping 公网           : "; ping -c 2 -t 2 223.5.5.5 >/dev/null 2>&1 && ok "通" || fail "不通"
printf "  访问百度            : "
code=$(curl -s -o /dev/null -m 8 -w "%{http_code}" https://www.baidu.com 2>/dev/null)
[[ "$code" == "200" ]] && ok "HTTP 200" || fail "HTTP $code"

# ---------- 8. 结论 ----------
step "8/8" "结论"
echo
if pgrep -f verge-mihomo >/dev/null 2>&1 || netstat -rn -f inet 2>/dev/null | grep -q "198.18"; then
    warn "仍有残留, 建议 ${B}重启电脑${N} 让配置彻底生效后再登录 VPN"
else
    ok "✅ 彻底清理完成! mihomo 不会再被自动拉起, VPN 应能稳定连接"
    echo
    echo "${B}现在请登录公司 VPN(MotionPro)。${N}"
fi
echo
echo "${C}说明:${N}"
echo "  · 已禁用 clash-verge-service, Clash 的 TUN 模式暂时不可用(系统代理模式仍可用)。"
echo "  · 若日后需要恢复 TUN: 在 Clash Verge 设置里重装服务, 或执行"
echo "      sudo launchctl enable system/${SVC_LABEL}  然后重启"
echo "  · 用 Clash 上网时建议关掉 TUN 模式, 只用系统代理, 避免再干扰 VPN。"
