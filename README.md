# claude-terminal-notify

Claude Code hook：当 Claude 停止输出或需要你做决定时，弹出 macOS 系统通知，**点击通知精准跳回对应 Terminal Tab**。

适合同时开多个 Claude Code 会话的场景。

## 效果

- 通知显示项目名 + 路径，一眼知道是哪个会话
- 点击通知 → 精准切换到 Claude Code 所在的 Terminal 窗口和 Tab
- 支持多窗口 + 多 Tab 场景
- **两种场景均触发**：Claude 回复结束（Stop）和 Claude 需要用户确认（Notification）

## 环境要求

- macOS + Apple Terminal
- [Homebrew](https://brew.sh)
- Claude Code

## 安装

```bash
git clone https://github.com/kakaool/claude-terminal-notify.git
cd claude-terminal-notify
bash install.sh
```

安装脚本会自动完成：
1. 安装 `terminal-notifier`（via Homebrew）
2. 编译并注册 `ClaudeTermSwitch.app`（处理 `claude-jump://` URL scheme）
3. 将 hook 脚本写入 `~/.claude/hooks/notify-stop.sh`

### 手动配置（两步，各一次）

**① 添加 hook 到 `~/.claude/settings.json`：**

```json
{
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
    ],
    "Notification": [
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
}
```

- `Stop`：Claude 回复结束时触发
- `Notification`：Claude 需要用户确认（权限弹框、选项询问）时触发

**② macOS 权限：**

- 系统设置 → 通知 → **terminal-notifier** → 改为「横幅」
- 首次点击通知时，系统会询问是否允许 ClaudeTermSwitch 控制 Terminal → **允许**

### 验证

```bash
bash ~/.claude/hooks/notify-stop.sh
```

收到通知并能精准跳回 Tab 即安装成功。

## 卸载

```bash
bash uninstall.sh
```

卸载脚本会自动完成：
1. 移除 hook 脚本 `~/.claude/hooks/notify-stop.sh`
2. 注销并删除 `~/Applications/ClaudeTermSwitch.app`

为避免误删你的其它配置，以下两步需手动完成：

- 从 `~/.claude/settings.json` 的 `hooks` 字段中删除指向 `notify-stop.sh` 的 `Stop` / `Notification` 配置
- `terminal-notifier` 由 Homebrew 安装，如不再需要可自行移除：`brew uninstall terminal-notifier`

## 工作原理

```
Claude Code 停止输出
      ↓
notify-stop.sh 沿进程树找 Claude Code 的 TTY（如 ttys026）
      ↓
terminal-notifier 发送通知，URL 携带 TTY：claude-jump://ttys026
      ↓
用户点击通知
      ↓
ClaudeTermSwitch.app 实时遍历所有 Terminal 窗口/Tab，匹配 TTY
      ↓
精准切换到对应窗口和 Tab
```

用 TTY 作为稳定标识符，避免了 window index 在用户切换窗口后失效的问题。

## 超时抑制（5 分钟没点就别再烦你）

同一个“悬而未决的等待状态”从首次通知起计时：

- **5 分钟内**：照常（重复）提醒。
- **超过 5 分钟仍未处理**：不再对该等待状态发通知。
- **安静一段时间后又来新事件**：视为新的完成/等待，重置计时窗口并重新提醒。

状态按 TTY 记在 `~/.claude/.notify-state/`。可调环境变量：

| 变量 | 默认 | 说明 |
|---|---|---|
| `SUPPRESS_AFTER` | `300` | 抑制阈值（秒） |
| `NOTIFY_STATE_DIR` | `~/.claude/.notify-state` | 状态目录 |
| `NOTIFY_NOW` | 当前时间 | 注入 epoch 秒，用于测试 |
| `NOTIFY_DRY_RUN` | — | `=1` 时不弹通知，只打印 `NOTIFY`/`SUPPRESS` |

验证逻辑（无需 GUI）：

```bash
bash tests/notify-suppress-test.sh
```

## 文件结构

```
claude-terminal-notify/
├── install.sh                          # 一键安装脚本
├── uninstall.sh                        # 一键卸载脚本
├── hooks/
│   └── notify-stop.sh                  # Claude Code Stop hook（含超时抑制）
├── scripts/
│   └── ClaudeTermSwitch.applescript    # URL handler App 源码
└── tests/
    └── notify-suppress-test.sh         # 超时抑制逻辑的命令行验证
```

## License

MIT
