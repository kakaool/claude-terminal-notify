#!/bin/bash
set -e

echo "==> 卸载 claude-terminal-notify"

# 检查平台
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo "错误：仅支持 macOS + Apple Terminal"
    exit 1
fi

# 1. 移除 hook 脚本
if [[ -f ~/.claude/hooks/notify-stop.sh ]]; then
    echo "--> 移除 hook 脚本 ~/.claude/hooks/notify-stop.sh"
    rm -f ~/.claude/hooks/notify-stop.sh
else
    echo "--> hook 脚本不存在，跳过"
fi

# 2. 注销并删除 ClaudeTermSwitch.app
app=~/Applications/ClaudeTermSwitch.app
if [[ -d "$app" ]]; then
    echo "--> 注销并删除 ClaudeTermSwitch.app"
    /System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister -u "$app" 2>/dev/null || true
    rm -rf "$app"
else
    echo "--> ClaudeTermSwitch.app 不存在，跳过"
fi

echo ""
echo "✅ 卸载完成！还需手动完成以下两步："
echo ""
echo "【1】从 ~/.claude/settings.json 的 hooks 字段中删除 Stop / Notification 里指向"
echo "     notify-stop.sh 的 hook 配置（本脚本不自动修改 settings.json，避免误删你的其它配置）。"
echo ""
echo "【2】terminal-notifier 由 Homebrew 安装，如不再需要可自行移除："
echo "     brew uninstall terminal-notifier"
echo ""
