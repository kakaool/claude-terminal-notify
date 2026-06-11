#!/bin/bash
# Claude Code Stop hook：发送通知，点击精准跳回对应 Terminal Tab
#
# 超时抑制：同一个“悬而未决等待状态”从首次通知起计时，SUPPRESS_AFTER 秒内照常
# （重复）提醒；超时仍未处理则不再提醒。被抑制后若隔了一段安静期（> SUPPRESS_AFTER）
# 又来新事件，视为新的完成/等待状态，重置计时窗口并重新提醒。
#
# 可调/可测：
#   SUPPRESS_AFTER   抑制阈值秒数（默认 300 = 5 分钟）
#   NOTIFY_NOW       注入“当前时间”（epoch 秒），用于命令行复现/测试
#   NOTIFY_DRY_RUN   =1 时不真弹通知，只打印 NOTIFY / SUPPRESS（用于断言）
#   NOTIFY_STATE_DIR 状态目录（默认 ~/.claude/.notify-state）

SUPPRESS_AFTER="${SUPPRESS_AFTER:-300}"
STATE_DIR="${NOTIFY_STATE_DIR:-$HOME/.claude/.notify-state}"

now() { echo "${NOTIFY_NOW:-$(date +%s)}"; }

proj=$(basename "$PWD")
cwd="$PWD"

# 沿进程树向上找 Claude Code 进程的 TTY
pid=$$
tty_name=""
for i in $(seq 1 6); do
    pid=$(ps -p $pid -o ppid= 2>/dev/null | tr -d ' ')
    [ -z "$pid" ] && break
    t=$(ps -p $pid -o tty= 2>/dev/null | tr -d ' ')
    [ "$t" != "??" ] && [ -n "$t" ] && tty_name="$t" && break
done

# 抑制判定：按 TTY（取不到则用固定 key）维护状态文件，内容为：window_start last_seen
key="${tty_name:-notty}"
key_safe=$(printf '%s' "$key" | tr -c 'A-Za-z0-9' '_')
mkdir -p "$STATE_DIR"
state_file="$STATE_DIR/$key_safe"

t_now=$(now)
window_start="$t_now"
if [ -f "$state_file" ]; then
    read -r prev_start prev_seen < "$state_file" 2>/dev/null
    : "${prev_start:=$t_now}" "${prev_seen:=$t_now}"
    gap=$(( t_now - prev_seen ))
    if [ "$gap" -le "$SUPPRESS_AFTER" ]; then
        # 仍属同一等待状态：沿用原计时窗口
        window_start="$prev_start"
    fi
    # gap > SUPPRESS_AFTER：安静期后的新事件，window_start 重置为现在（保持上面的默认值）
fi

# 落盘新状态（无论是否抑制都更新 last_seen，确保安静期判定正确）
printf '%s %s\n' "$window_start" "$t_now" > "$state_file"

elapsed=$(( t_now - window_start ))
if [ "$elapsed" -gt "$SUPPRESS_AFTER" ]; then
    [ "$NOTIFY_DRY_RUN" = "1" ] && echo "SUPPRESS"
    exit 0
fi

# —— 到这里：需要提醒 ——
if [ "$NOTIFY_DRY_RUN" = "1" ]; then
    echo "NOTIFY"
    exit 0
fi

if [ -n "$tty_name" ]; then
    /opt/homebrew/bin/terminal-notifier \
        -title "Claude Code" \
        -subtitle "$proj" \
        -message "$cwd" \
        -sound Ping \
        -open "claude-jump://$tty_name"
else
    /opt/homebrew/bin/terminal-notifier \
        -title "Claude Code" \
        -subtitle "$proj" \
        -message "$cwd" \
        -sound Ping \
        -activate com.apple.Terminal
fi
