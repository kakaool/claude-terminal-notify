#!/bin/bash
set -e

echo "==> 安装 claude-terminal-notify"

# 检查平台
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo "错误：仅支持 macOS + Apple Terminal"
    exit 1
fi

# 1. 安装 terminal-notifier
if ! command -v terminal-notifier &>/dev/null; then
    echo "--> 安装 terminal-notifier..."
    brew install terminal-notifier
else
    echo "--> terminal-notifier 已安装，跳过"
fi

# 2. 编译 ClaudeTermSwitch.app
echo "--> 编译 ClaudeTermSwitch.app..."
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
mkdir -p ~/Applications
osacompile -o ~/Applications/ClaudeTermSwitch.app "$SCRIPT_DIR/scripts/ClaudeTermSwitch.applescript"

pb="/usr/libexec/PlistBuddy"
plist=~/Applications/ClaudeTermSwitch.app/Contents/Info.plist
$pb -c "Add :CFBundleIdentifier string im.sca.claude-term-switch" "$plist" 2>/dev/null || true
$pb -c "Add :LSUIElement bool true" "$plist" 2>/dev/null || true
$pb -c "Add :CFBundleURLTypes array" "$plist" 2>/dev/null || true
$pb -c "Add :CFBundleURLTypes:0 dict" "$plist" 2>/dev/null || true
$pb -c "Add :CFBundleURLTypes:0:CFBundleURLName string 'Claude Terminal Switch'" "$plist" 2>/dev/null || true
$pb -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes array" "$plist" 2>/dev/null || true
$pb -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes:0 string claude-jump" "$plist" 2>/dev/null || true

codesign --force --deep --sign - ~/Applications/ClaudeTermSwitch.app
xattr -cr ~/Applications/ClaudeTermSwitch.app
/System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister -f ~/Applications/ClaudeTermSwitch.app

# 3. 安装 hook 脚本
echo "--> 安装 hook 脚本..."
mkdir -p ~/.claude/hooks
cp "$SCRIPT_DIR/hooks/notify-stop.sh" ~/.claude/hooks/notify-stop.sh
chmod +x ~/.claude/hooks/notify-stop.sh

echo ""
echo "✅ 安装完成！还需手动完成以下两步："
echo ""
echo "【1】在 ~/.claude/settings.json 的 hooks 字段添加："
cat << 'JSON'
"hooks": {
  "Stop": [
    {
      "matcher": "",
      "hooks": [
        {
          "type": "command",
          "command": "bash ~/.claude/hooks/notify-stop.sh"
        }
      ]
    }
  ]
}
JSON
echo ""
echo "【2】macOS 权限（各需一次）："
echo "  · 系统设置 → 通知 → terminal-notifier → 改为「横幅」"
echo "  · 首次点击通知时，允许 ClaudeTermSwitch 控制 Terminal"
echo ""
echo "验证：bash ~/.claude/hooks/notify-stop.sh"
