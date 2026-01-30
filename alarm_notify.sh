#!/bin/bash

# Claude Code 알람 프로그램
# 시스템 다이얼로그 팝업 + 음성 알림 + 터미널 이동 옵션 + 문서/Cursor 열기 옵션
# 특정 터미널 탭으로 이동 + 조건부 알람 표시 지원

# 메시지 파라미터 (기본값: 작업 완료)
MESSAGE="${1:-작업이 완료되었습니다}"
NOTIFICATION_MESSAGE="${2:-모든 작업이 완료되었습니다! 🎉}"
DOCUMENT_PATH="${3:-}"  # 선택적 파라미터: 문서 경로
PROJECT_PATH="${4:-$(pwd)}"  # 선택적 파라미터: 프로젝트 경로 (기본값: 현재 디렉토리)
CLAUDE_TTY="${5:-}"  # 선택적 파라미터: Claude가 실행 중인 tty (예: /dev/ttys001)

# tty가 제공되지 않으면 부모 프로세스의 tty 자동 감지
if [ -z "$CLAUDE_TTY" ]; then
    # 부모 프로세스 체인을 따라가며 tty 찾기
    CURRENT_PID=$$
    for i in 1 2 3 4 5; do
        PARENT_PID=$(ps -p $CURRENT_PID -o ppid= 2>/dev/null | tr -d ' ')
        [ -z "$PARENT_PID" ] && break
        PARENT_TTY=$(ps -p $PARENT_PID -o tty= 2>/dev/null | tr -d ' ')
        if [ -n "$PARENT_TTY" ] && [ "$PARENT_TTY" != "??" ]; then
            CLAUDE_TTY="/dev/$PARENT_TTY"
            break
        fi
        CURRENT_PID=$PARENT_PID
    done
fi

# ===== 터미널 탭 관련 함수들 =====

# 실행 중인 터미널 앱 감지
detect_terminal_app() {
    # osascript로 실행 중인 앱 확인 (pgrep보다 정확함)
    if osascript -e 'tell application "System Events" to (name of processes) contains "iTerm2"' 2>/dev/null | grep -q "true"; then
        echo "iTerm2"
    elif osascript -e 'tell application "System Events" to (name of processes) contains "Terminal"' 2>/dev/null | grep -q "true"; then
        echo "Terminal"
    else
        echo ""
    fi
}

DETECTED_TERMINAL=$(detect_terminal_app)

# 활성 탭의 tty 확인 (터미널 앱에 따라 다름)
get_active_tty() {
    if [ "$DETECTED_TERMINAL" = "iTerm2" ]; then
        osascript -e 'tell application "iTerm2"
            tell current session of current tab of current window
                return tty
            end tell
        end tell' 2>/dev/null
    elif [ "$DETECTED_TERMINAL" = "Terminal" ]; then
        osascript -e 'tell application "Terminal"
            return tty of selected tab of front window
        end tell' 2>/dev/null
    fi
}

# 사용자가 Claude 탭에 있는지 확인
is_user_in_claude_tab() {
    # CLAUDE_TTY가 없으면 false
    [ -z "$CLAUDE_TTY" ] && return 1
    [ -z "$DETECTED_TERMINAL" ] && return 1

    # 터미널이 최전면이 아니면 false
    FRONTMOST=$(osascript -e 'tell application "System Events" to get name of first process whose frontmost is true' 2>/dev/null)
    if [ "$FRONTMOST" != "$DETECTED_TERMINAL" ]; then
        return 1
    fi

    # 활성 탭의 tty와 Claude tty 비교
    ACTIVE_TTY=$(get_active_tty)
    [ "$ACTIVE_TTY" = "$CLAUDE_TTY" ]
}

# tty로 탭 이름 가져오기
get_tab_name_by_tty() {
    if [ "$DETECTED_TERMINAL" = "Terminal" ]; then
        osascript <<EOF 2>/dev/null
tell application "Terminal"
    repeat with w in windows
        repeat with t in tabs of w
            if tty of t is "$CLAUDE_TTY" then
                return custom title of t
            end if
        end repeat
    end repeat
    return ""
end tell
EOF
    elif [ "$DETECTED_TERMINAL" = "iTerm2" ]; then
        osascript <<EOF 2>/dev/null
tell application "iTerm2"
    repeat with w in windows
        repeat with t in tabs of w
            repeat with s in sessions of t
                if tty of s is "$CLAUDE_TTY" then
                    return name of t
                end if
            end repeat
        end repeat
    end repeat
    return ""
end tell
EOF
    fi
}

# 특정 tty를 가진 탭으로 이동
navigate_to_claude_tab() {
    if [ "$DETECTED_TERMINAL" = "iTerm2" ]; then
        osascript <<EOF
tell application "iTerm2"
    activate
    repeat with w in windows
        repeat with t in tabs of w
            repeat with s in sessions of t
                if tty of s is "$CLAUDE_TTY" then
                    select t
                    select s
                    return
                end if
            end repeat
        end repeat
    end repeat
end tell
EOF
    elif [ "$DETECTED_TERMINAL" = "Terminal" ]; then
        osascript <<EOF
tell application "Terminal"
    activate
    repeat with w in windows
        repeat with t in tabs of w
            if tty of t is "$CLAUDE_TTY" then
                set selected tab of w to t
                -- 윈도우를 최전면으로 가져오기
                set index of w to 1
                return
            end if
        end repeat
    end repeat
end tell
EOF
    fi
}

# ===== 다이얼로그 표시 여부 결정 =====

SHOW_DIALOG=true
if [ -n "$CLAUDE_TTY" ] && is_user_in_claude_tab; then
    SHOW_DIALOG=false
    echo "ℹ️ 이미 Claude 탭에 있어 다이얼로그를 생략합니다."
fi

# 시스템 알림 (알림 센터) - 항상 표시
osascript -e "display notification \"$NOTIFICATION_MESSAGE\" with title \"Claude Code\" sound name \"Glass\"" &

# 탭 이름 가져오기 (다이얼로그에 표시용)
TAB_NAME=""
if [ -n "$CLAUDE_TTY" ]; then
    TAB_NAME=$(get_tab_name_by_tty)
fi
TAB_INFO=""
if [ -n "$TAB_NAME" ]; then
    TAB_INFO="
📍 이동할 탭: $TAB_NAME"
fi

# 조건부 시스템 다이얼로그 팝업 (버튼 구성: 문서 경로 여부에 따라 다름)
# ESC 키 또는 "확인" 버튼 = 취소 (아무 동작 안 함)
BUTTON_RESULT=""
if [ "$SHOW_DIALOG" = true ]; then
    if [ -n "$DOCUMENT_PATH" ]; then
        # 문서가 있으면 3개 버튼: 확인(취소), 터미널 열기, 보고서 보기
        BUTTON_RESULT=$(osascript -e "display dialog \"✅ $MESSAGE$TAB_INFO

[ESC 또는 확인 = 닫기]\" with title \"Claude Code 알림\" buttons {\"확인\", \"터미널 열기\", \"보고서 보기\"} default button \"터미널 열기\" cancel button \"확인\" with icon note" 2>&1)
    else
        # 문서가 없으면 3개 버튼: 확인(취소), 터미널 열기, Cursor로 열기
        BUTTON_RESULT=$(osascript -e "display dialog \"✅ $MESSAGE$TAB_INFO

[ESC 또는 확인 = 닫기]\" with title \"Claude Code 알림\" buttons {\"확인\", \"터미널 열기\", \"Cursor로 열기\"} default button \"터미널 열기\" cancel button \"확인\" with icon note" 2>&1)
    fi

    # ESC 또는 "확인" 버튼 감지 (User canceled 에러)
    if echo "$BUTTON_RESULT" | grep -qE "(User canceled|-128)"; then
        echo "ℹ️ 취소되었습니다."
        exit 0
    fi
fi

# 버튼 결과 확인
if echo "$BUTTON_RESULT" | grep -q "Cursor로 열기"; then
    # Cursor IDE로 열기
    if [ -d "$PROJECT_PATH" ]; then
        # 백그라운드로 프로젝트 열기
        cursor "$PROJECT_PATH" &

        # Cursor 프로세스가 시작될 때까지 대기
        sleep 1

        # Cursor 앱 활성화 (포그라운드로 가져오기)
        open -a "Cursor"

        # System Events로 Cursor 앱을 최전면으로 가져오기
        osascript <<EOF
tell application "Cursor"
    activate
end tell

tell application "System Events"
    try
        tell process "Cursor"
            set frontmost to true
            -- 최소화된 창이 있으면 복원
            repeat with w in windows
                if value of attribute "AXMinimized" of w is true then
                    set value of attribute "AXMinimized" of w to false
                end if
            end repeat
        end tell
    end try
end tell
EOF

        echo "✅ Cursor로 프로젝트를 열었습니다: $PROJECT_PATH"

        # 문서가 있으면 Cursor에서 해당 문서도 열기
        if [ -n "$DOCUMENT_PATH" ] && [ -f "$DOCUMENT_PATH" ]; then
            sleep 0.5  # Cursor가 완전히 열릴 때까지 추가 대기
            cursor "$DOCUMENT_PATH"
            echo "✅ Cursor에서 문서도 열었습니다: $DOCUMENT_PATH"
        fi
    else
        echo "❌ 프로젝트 경로를 찾을 수 없습니다: $PROJECT_PATH"
    fi

elif echo "$BUTTON_RESULT" | grep -q "보고서 보기"; then
    # 보고서를 브라우저에서 열기
    if [ -n "$DOCUMENT_PATH" ] && [ -f "$DOCUMENT_PATH" ]; then
        ~/open_document.sh "$DOCUMENT_PATH"
        echo "✅ 브라우저에서 보고서를 열었습니다!"
    else
        echo "❌ 문서를 찾을 수 없습니다: $DOCUMENT_PATH"
    fi

elif echo "$BUTTON_RESULT" | grep -q "터미널 열기"; then
    # CLAUDE_TTY가 있으면 해당 탭으로 직접 이동
    if [ -n "$CLAUDE_TTY" ]; then
        navigate_to_claude_tab
        echo "✅ Claude 탭으로 이동했습니다!"
    else
        # 기존 로직: 터미널 앱 활성화 및 최소화 해제
        # iTerm2, Warp, Terminal 순서로 실행 중인 앱 찾기
        TERMINAL_APP=""

        if pgrep -x "iTerm2" > /dev/null; then
            TERMINAL_APP="iTerm2"
        elif pgrep -x "Warp" > /dev/null; then
            TERMINAL_APP="Warp"
        elif pgrep -x "Terminal" > /dev/null; then
            TERMINAL_APP="Terminal"
        fi

        if [ -n "$TERMINAL_APP" ]; then
            # 방법 1: open 명령으로 앱 활성화 (최소화 해제 포함)
            open -a "$TERMINAL_APP"

            # 방법 2: System Events를 통해 Dock 아이콘 클릭하여 모든 창 복원
            osascript <<EOF
tell application "System Events"
    tell dock preferences
        set autohide to false
    end tell
    try
        tell process "$TERMINAL_APP"
            set frontmost to true
            -- 모든 창 복원
            repeat with w in windows
                if value of attribute "AXMinimized" of w is true then
                    set value of attribute "AXMinimized" of w to false
                end if
            end repeat
        end tell
    end try
end tell
EOF
        else
            # 실행 중인 터미널이 없으면 기본 터미널 열기
            open -a "Terminal"
        fi

        echo "✅ 터미널로 이동했습니다!"
    fi
else
    echo "✅ 알람이 확인되었습니다!"
fi

