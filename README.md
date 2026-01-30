# Claude Alarm

macOS용 Claude Code 알림 시스템입니다. Claude Code 작업 완료 시 시스템 알림과 다이얼로그를 표시하고, 특정 터미널 탭으로 이동할 수 있습니다.

## 주요 기능

- **시스템 알림**: 알림 센터에 알림 표시 (소리 포함)
- **다이얼로그 팝업**: 버튼으로 다양한 액션 선택
- **스마트 탭 이동**: Claude가 실행 중인 정확한 터미널 탭으로 이동
- **조건부 다이얼로그**: 이미 Claude 탭에 있으면 다이얼로그 생략
- **문서 열기**: 마크다운 문서를 HTML로 변환하여 브라우저에서 열기
- **Cursor IDE 연동**: 프로젝트를 Cursor IDE에서 열기

## 지원 환경

- macOS (AppleScript 사용)
- Terminal.app, iTerm2 지원

## 설치

```bash
# 스크립트 복사
cp alarm_notify.sh ~/alarm_notify.sh
cp open_document.sh ~/open_document.sh
cp markdown_to_html.py ~/markdown_to_html.py

# 실행 권한 부여
chmod +x ~/alarm_notify.sh ~/open_document.sh ~/markdown_to_html.py
```

## 사용법

### 기본 사용

```bash
~/alarm_notify.sh "메시지" "알림 텍스트"
```

### 파라미터

| 순서 | 파라미터 | 설명 | 기본값 |
|------|----------|------|--------|
| 1 | 메시지 | 다이얼로그에 표시될 메시지 | "작업이 완료되었습니다" |
| 2 | 알림 텍스트 | 알림 센터에 표시될 텍스트 | "모든 작업이 완료되었습니다! 🎉" |
| 3 | 문서 경로 | (선택) 보고서 보기 버튼 활성화 | - |
| 4 | 프로젝트 경로 | (선택) Cursor로 열 프로젝트 | 현재 디렉토리 |
| 5 | TTY | (선택) Claude 실행 중인 TTY | 자동 감지 |

### 예시

```bash
# 기본 알림
~/alarm_notify.sh "작업 완료" "테스트가 완료되었습니다!"

# 문서와 함께
~/alarm_notify.sh "보고서 완료" "분석 보고서가 생성되었습니다" ~/reports/analysis.md

# 특정 프로젝트
~/alarm_notify.sh "작업 완료" "프로젝트 수정 완료" "" ~/projects/myproject
```

## 버튼 동작

### 문서가 없을 때
- **확인** / **ESC**: 닫기 (아무 동작 없음)
- **터미널 열기**: Claude 탭으로 이동
- **Cursor로 열기**: 프로젝트를 Cursor IDE에서 열기

### 문서가 있을 때
- **확인** / **ESC**: 닫기 (아무 동작 없음)
- **터미널 열기**: Claude 탭으로 이동
- **보고서 보기**: 마크다운을 HTML로 변환하여 브라우저에서 열기

## Claude Code 연동

`~/.claude/CLAUDE.md`에 다음 내용을 추가하여 Claude Code와 연동할 수 있습니다:

```markdown
# Notification System

항상 다음 상황에서 ~/alarm_notify.sh를 실행하여 사용자에게 알림을 보내세요:

1. **작업 완료 시**: 요청한 작업이 완전히 끝났을 때
2. **사용자 상호작용 필요 시**: 질문, 승인 요청 등
3. **중요한 오류 발생 시**: 사용자 개입이 필요한 경우

예시:
- 작업 완료: `~/alarm_notify.sh "작업 완료" "모든 작업이 완료되었습니다! 🎉"`
- 질문 시: `~/alarm_notify.sh "입력 필요" "Claude가 질문을 기다리고 있습니다"`
```

## 파일 구조

```
claude_alarm/
├── alarm_notify.sh      # 메인 알림 스크립트
├── open_document.sh     # 마크다운 문서 열기 스크립트
├── markdown_to_html.py  # 마크다운 → HTML 변환기
└── README.md
```

## 라이센스

MIT License
