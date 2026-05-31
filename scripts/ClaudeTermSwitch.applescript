-- ClaudeTermSwitch：处理 claude-jump://ttysXXX URL
-- 在点击通知时实时用 TTY 定位 Terminal Tab，精准跳转
on open location theURL
    try
        set targetTTY to text 15 thru -1 of theURL
        tell application "Terminal"
            activate
            repeat with wIdx from 1 to count of windows
                repeat with tIdx from 1 to count of tabs of window wIdx
                    if tty of tab tIdx of window wIdx contains targetTTY then
                        set index of window wIdx to 1
                        set selected tab of window 1 to tab tIdx of window 1
                        return
                    end if
                end repeat
            end repeat
        end tell
    end try
end open location
