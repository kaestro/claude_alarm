#!/usr/bin/env python3
"""
마크다운을 읽기 쉬운 HTML로 변환하는 스크립트
GitHub 스타일 CSS 포함
"""

import sys
import re
import html
from pathlib import Path

def is_table_separator(line):
    """테이블 구분선인지 확인 (예: |---|---|)"""
    if not line.strip():
        return False
    # 파이프와 대시, 콜론만 포함하는지 확인
    cleaned = line.strip().replace('|', '').replace('-', '').replace(':', '').replace(' ', '')
    return len(cleaned) == 0 and '|' in line and '-' in line

def convert_markdown_to_html(markdown_text):
    """기본적인 마크다운을 HTML로 변환"""
    lines = markdown_text.split('\n')
    html_lines = []
    in_code_block = False
    code_language = ''
    in_list = False
    in_table = False
    table_headers = []

    i = 0
    while i < len(lines):
        line = lines[i]

        # 테이블 감지 (현재 줄과 다음 줄을 확인)
        if (not in_code_block and not in_table and
            i + 1 < len(lines) and
            '|' in line and
            is_table_separator(lines[i + 1])):

            # 테이블 시작
            in_table = True
            table_headers = [cell.strip() for cell in line.split('|')[1:-1]]

            # 테이블 HTML 시작
            html_lines.append('<table>')
            html_lines.append('<thead><tr>')
            for header in table_headers:
                html_lines.append(f'<th>{process_inline_formatting(header)}</th>')
            html_lines.append('</tr></thead>')
            html_lines.append('<tbody>')

            # 구분선 스킵
            i += 2
            continue

        # 테이블 행 처리
        if in_table and '|' in line and line.strip():
            cells = [cell.strip() for cell in line.split('|')[1:-1]]
            html_lines.append('<tr>')
            for cell in cells:
                html_lines.append(f'<td>{process_inline_formatting(cell)}</td>')
            html_lines.append('</tr>')
            i += 1
            continue
        elif in_table and not ('|' in line and line.strip()):
            # 테이블 종료
            html_lines.append('</tbody>')
            html_lines.append('</table>')
            in_table = False

        # 코드 블록
        if line.strip().startswith('```'):
            if not in_code_block:
                code_language = line.strip()[3:].strip()
                in_code_block = True
                html_lines.append(f'<pre><code class="language-{code_language}">')
            else:
                in_code_block = False
                html_lines.append('</code></pre>')
            i += 1
            continue

        if in_code_block:
            html_lines.append(html.escape(line))
            i += 1
            continue

        # 제목
        if line.startswith('# '):
            html_lines.append(f'<h1>{html.escape(line[2:])}</h1>')
        elif line.startswith('## '):
            html_lines.append(f'<h2>{html.escape(line[3:])}</h2>')
        elif line.startswith('### '):
            html_lines.append(f'<h3>{html.escape(line[4:])}</h3>')
        elif line.startswith('#### '):
            html_lines.append(f'<h4>{html.escape(line[5:])}</h4>')

        # 리스트
        elif line.strip().startswith('- ') or line.strip().startswith('* '):
            if not in_list:
                html_lines.append('<ul>')
                in_list = True
            content = line.strip()[2:]
            # 볼드, 이탤릭, 인라인 코드 처리
            content = process_inline_formatting(content)
            html_lines.append(f'<li>{content}</li>')
        elif line.strip() and line[0].isdigit() and '. ' in line[:4]:
            if not in_list:
                html_lines.append('<ol>')
                in_list = True
            content = line.strip().split('. ', 1)[1] if '. ' in line else line
            content = process_inline_formatting(content)
            html_lines.append(f'<li>{content}</li>')

        # 수평선
        elif line.strip() in ['---', '***', '___']:
            if in_list:
                html_lines.append('</ul>' if '<ul>' in '\n'.join(html_lines[-5:]) else '</ol>')
                in_list = False
            html_lines.append('<hr>')

        # 빈 줄
        elif not line.strip():
            if in_list:
                html_lines.append('</ul>' if '<ul>' in '\n'.join(html_lines[-5:]) else '</ol>')
                in_list = False
            html_lines.append('<br>')

        # 일반 텍스트
        else:
            if in_list and not line.startswith('  '):
                html_lines.append('</ul>' if '<ul>' in '\n'.join(html_lines[-5:]) else '</ol>')
                in_list = False

            content = process_inline_formatting(line)
            if content.strip():
                html_lines.append(f'<p>{content}</p>')

        # 다음 줄로 이동
        i += 1

    # 닫지 않은 태그 처리
    if in_list:
        html_lines.append('</ul>')
    if in_table:
        html_lines.append('</tbody>')
        html_lines.append('</table>')

    return '\n'.join(html_lines)

def process_inline_formatting(text):
    """인라인 포맷팅 처리 (볼드, 이탤릭, 코드)"""
    # 인라인 코드
    text = re.sub(r'`([^`]+)`', r'<code>\1</code>', text)

    # 볼드
    text = re.sub(r'\*\*([^*]+)\*\*', r'<strong>\1</strong>', text)
    text = re.sub(r'__([^_]+)__', r'<strong>\1</strong>', text)

    # 이탤릭
    text = re.sub(r'\*([^*]+)\*', r'<em>\1</em>', text)
    text = re.sub(r'_([^_]+)_', r'<em>\1</em>', text)

    # 링크
    text = re.sub(r'\[([^\]]+)\]\(([^)]+)\)', r'<a href="\2">\1</a>', text)

    return text

def create_html_document(markdown_file):
    """마크다운 파일을 읽고 HTML 문서 생성"""
    markdown_path = Path(markdown_file)

    if not markdown_path.exists():
        print(f"Error: File {markdown_file} not found")
        sys.exit(1)

    with open(markdown_path, 'r', encoding='utf-8') as f:
        markdown_content = f.read()

    html_body = convert_markdown_to_html(markdown_content)

    # GitHub 스타일 CSS 포함
    html_template = f"""<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>{markdown_path.stem}</title>
    <style>
        body {{
            font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Helvetica, Arial, sans-serif;
            line-height: 1.6;
            max-width: 900px;
            margin: 40px auto;
            padding: 0 20px;
            background-color: #ffffff;
            color: #24292e;
        }}
        h1 {{
            font-size: 2em;
            border-bottom: 1px solid #eaecef;
            padding-bottom: 0.3em;
            margin-top: 24px;
            margin-bottom: 16px;
        }}
        h2 {{
            font-size: 1.5em;
            border-bottom: 1px solid #eaecef;
            padding-bottom: 0.3em;
            margin-top: 24px;
            margin-bottom: 16px;
        }}
        h3 {{
            font-size: 1.25em;
            margin-top: 24px;
            margin-bottom: 16px;
        }}
        h4 {{
            font-size: 1em;
            margin-top: 24px;
            margin-bottom: 16px;
        }}
        p {{
            margin-top: 0;
            margin-bottom: 16px;
        }}
        code {{
            background-color: rgba(27, 31, 35, 0.05);
            border-radius: 3px;
            padding: 0.2em 0.4em;
            font-family: "SFMono-Regular", Consolas, "Liberation Mono", Menlo, monospace;
            font-size: 85%;
        }}
        pre {{
            background-color: #f6f8fa;
            border-radius: 6px;
            padding: 16px;
            overflow: auto;
            line-height: 1.45;
            margin-bottom: 16px;
        }}
        pre code {{
            background-color: transparent;
            padding: 0;
            font-size: 100%;
            display: block;
            white-space: pre;
        }}
        ul, ol {{
            padding-left: 2em;
            margin-top: 0;
            margin-bottom: 16px;
        }}
        li {{
            margin-bottom: 0.25em;
        }}
        hr {{
            height: 0.25em;
            padding: 0;
            margin: 24px 0;
            background-color: #e1e4e8;
            border: 0;
        }}
        a {{
            color: #0366d6;
            text-decoration: none;
        }}
        a:hover {{
            text-decoration: underline;
        }}
        strong {{
            font-weight: 600;
        }}
        table {{
            border-collapse: collapse;
            width: 100%;
            margin-bottom: 16px;
        }}
        table th, table td {{
            padding: 6px 13px;
            border: 1px solid #dfe2e5;
        }}
        table th {{
            background-color: #f6f8fa;
            font-weight: 600;
        }}
        blockquote {{
            padding: 0 1em;
            color: #6a737d;
            border-left: 0.25em solid #dfe2e5;
            margin: 0 0 16px 0;
        }}
    </style>
</head>
<body>
    {html_body}
</body>
</html>"""

    return html_template

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: markdown_to_html.py <markdown_file>")
        sys.exit(1)

    markdown_file = sys.argv[1]
    html_content = create_html_document(markdown_file)

    # HTML 파일로 저장
    output_file = Path(markdown_file).with_suffix('.html')
    with open(output_file, 'w', encoding='utf-8') as f:
        f.write(html_content)

    print(str(output_file))
