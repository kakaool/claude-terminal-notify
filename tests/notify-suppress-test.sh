#!/bin/bash
# notify-stop.sh 超时抑制逻辑的命令行验证（无需 GUI）。
# 通过注入时钟（NOTIFY_NOW）+ dry-run（NOTIFY_DRY_RUN）断言 NOTIFY/SUPPRESS。
set -u

HOOK="$(cd "$(dirname "$0")/.." && pwd)/hooks/notify-stop.sh"
STATE_DIR="$(mktemp -d)"
trap 'rm -rf "$STATE_DIR"' EXIT

export NOTIFY_DRY_RUN=1
export NOTIFY_STATE_DIR="$STATE_DIR"
export SUPPRESS_AFTER=300

fail=0
run() { NOTIFY_NOW="$1" bash "$HOOK"; }
check() {
    local label="$1" at="$2" want="$3"
    local got; got="$(run "$at")"
    if [ "$got" = "$want" ]; then
        echo "✅ $label (t=$at): $got"
    else
        echo "❌ $label (t=$at): 期望 $want，实际 $got"
        fail=1
    fi
}

T0=1000
check "首次提醒"           $((T0))      NOTIFY    # 窗口开始
check "窗口内 +2min"       $((T0+120))  NOTIFY    # 仍在 5 分钟内，照常重发
check "超时 +6min"         $((T0+360))  SUPPRESS  # 超过 300s，停止提醒
check "安静期后新事件"     $((T0+360+400)) NOTIFY  # 距上次 >300s，视为新事件，恢复

if [ "$fail" -eq 0 ]; then
    echo "🎉 全部通过"
else
    echo "💥 存在失败用例"
fi
exit "$fail"
