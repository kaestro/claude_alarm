#!/bin/bash

# 마크다운 문서를 읽기 쉬운 HTML로 변환하여 브라우저에서 여는 스크립트

if [ $# -eq 0 ]; then
    echo "Usage: open_document.sh <markdown_file>"
    exit 1
fi

MARKDOWN_FILE="$1"

if [ ! -f "$MARKDOWN_FILE" ]; then
    echo "Error: File $MARKDOWN_FILE not found"
    exit 1
fi

# Python 스크립트로 HTML 변환
HTML_FILE=$(python3 ~/markdown_to_html.py "$MARKDOWN_FILE")

if [ $? -eq 0 ] && [ -f "$HTML_FILE" ]; then
    # 기본 브라우저에서 열기
    open "$HTML_FILE"
    echo "✅ 문서를 브라우저에서 열었습니다: $HTML_FILE"
else
    echo "❌ HTML 변환 실패"
    exit 1
fi
