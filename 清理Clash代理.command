#!/usr/bin/env bash
# ============================================================
# 清理Clash代理.command  ——  双击即可运行(自动请求管理员权限)
# 作用: 优先调用同目录主脚本, 兼容 ~/scripts/clash-cleanup.sh
#       彻底清理 Clash 的系统代理 / TUN 劫持 / DNS 残留
# ============================================================
set -u

clear
echo "================================================"
echo "  清理 Clash(代理 + TUN + DNS)  桌面快捷方式"
echo "================================================"
echo

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
MAIN="$SCRIPT_DIR/clash-cleanup.sh"
if [[ ! -f "$MAIN" ]]; then
    MAIN="$HOME/scripts/clash-cleanup.sh"
fi
if [[ ! -f "$MAIN" ]]; then
    echo "[错误] 未找到主脚本: $MAIN"
    read -r -p "按回车键关闭本窗口..."
    exit 1
fi

echo "即将以管理员权限运行(会提示输入 macOS 密码, 输入时不显示字符, 属正常)..."
echo
sudo bash "$MAIN"
rc=$?

echo
echo "------------------------------------------------"
echo "脚本执行结束 (退出码: $rc)。"
echo
read -r -p "按回车键关闭本窗口..."
exit $rc
