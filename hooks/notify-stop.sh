#!/bin/bash
# Claude Code Stop hook：发送通知，点击精准跳回对应 Terminal Tab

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
