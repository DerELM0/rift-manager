"""GDD-Markdown in druckfertiges HTML umwandeln (Teil von build_pdf.py).

Aufruf: python md2html.py <GDD.md> <Ausgabe.html>
Kann Überschriften, Absätze, Listen, Tabellen, Zitate, Codeblöcke und LaTeX-Blöcke
(gesetzt mit KaTeX aus dem Netz). Liegt neben der HTML-Datei eine toc_pages.json
(id -> Seite), stehen die Seitenzahlen im Inhaltsverzeichnis, sonst Platzhalter 999.
"""
import html
import re
import sys

src, dst = sys.argv[1], sys.argv[2]
lines = open(src, encoding='utf-8').read().split('\n')

ESC = {'\\_': '\x01', '\\*': '\x02', '\\|': '\x03', '\\[': '\x04', '\\]': '\x05', '\\#': '\x06', '\\`': '\x07'}
UNESC = {'\x01': '_', '\x02': '*', '\x03': '|', '\x04': '[', '\x05': ']', '\x06': '#', '\x07': '`'}


def inline(text):
    for k, v in ESC.items():
        text = text.replace(k, v)
    codes = []

    def keep_code(m):
        codes.append('<code>' + html.escape(m.group(1)) + '</code>')
        return '\x10%d\x10' % (len(codes) - 1)
    text = re.sub(r'`([^`]+)`', keep_code, text)
    text = html.escape(text, quote=False)
    text = re.sub(r'\[([^\]]+)\]\(([^)]+)\)', r'<a href="\2">\1</a>', text)
    text = re.sub(r'\*\*(.+?)\*\*', r'<strong>\1</strong>', text)
    text = re.sub(r'(?<![\*\w])\*(?![\s*])(.+?)(?<![\s*])\*(?![\*\w])', r'<em>\1</em>', text)
    text = re.sub(r'\x10(\d+)\x10', lambda m: codes[int(m.group(1))], text)
    for k, v in UNESC.items():
        text = text.replace(k, html.escape(v))
    return text


def split_row(line):
    line = line.strip()
    for k, v in ESC.items():
        line = line.replace(k, v)
    if line.startswith('|'):
        line = line[1:]
    if line.endswith('|'):
        line = line[:-1]
    cells = [c.strip() for c in line.split('|')]
    out = []
    for c in cells:
        for k, v in UNESC.items():
            c = c.replace(k, '\\' + v)
        out.append(c)
    return out


LIST_RE = re.compile(r'^(\s*)([-*+]|\d+\.)\s+(.*)$')


def parse(block):
    out = []
    i = 0
    n = len(block)
    while i < n:
        line = block[i]
        s = line.strip()
        if not s:
            i += 1
            continue
        if s.startswith('```'):
            lang = s[3:].strip()
            body = []
            i += 1
            while i < n and not block[i].strip().startswith('```'):
                body.append(block[i])
                i += 1
            i += 1
            if lang in ('latex', 'math', 'tex'):
                out.append('<div class="math">$$' + html.escape('\n'.join(body)) + '$$</div>')
            else:
                out.append('<pre><code>' + html.escape('\n'.join(body)) + '</code></pre>')
            continue
        m = re.match(r'^(#{1,6})\s+(.*)$', s)
        if m:
            lvl = len(m.group(1))
            raw = m.group(2)
            sid = re.sub(r'[^\w\- äöüß]', '', raw.lower()).strip().replace(' ', '-')
            out.append('<h%d id="%s">%s</h%d>' % (lvl, sid, inline(raw), lvl))
            i += 1
            continue
        if re.match(r'^(-{3,}|\*{3,}|_{3,})$', s):
            out.append('<hr>')
            i += 1
            continue
        if s.startswith('>'):
            quote = []
            while i < n and block[i].strip().startswith('>'):
                q = block[i].strip()[1:]
                quote.append(q[1:] if q.startswith(' ') else q)
                i += 1
            out.append('<blockquote>' + parse(quote) + '</blockquote>')
            continue
        if s.startswith('|') and i + 1 < n and re.match(r'^\|?\s*:?-{2,}', block[i + 1].strip()):
            head = split_row(s)
            i += 2
            rows = []
            while i < n and block[i].strip().startswith('|'):
                rows.append(split_row(block[i]))
                i += 1
            t = '<table><thead><tr>' + ''.join('<th>%s</th>' % inline(c) for c in head) + '</tr></thead><tbody>'
            for r in rows:
                t += '<tr>' + ''.join('<td>%s</td>' % inline(c) for c in r) + '</tr>'
            out.append(t + '</tbody></table>')
            continue
        if LIST_RE.match(line):
            items = []
            while i < n:
                l = block[i]
                if not l.strip():
                    # Leerzeile: Liste geht weiter, wenn danach wieder ein Punkt oder Einzug kommt
                    if i + 1 < n and (LIST_RE.match(block[i + 1]) or block[i + 1].startswith('  ')):
                        i += 1
                        continue
                    break
                lm = LIST_RE.match(l)
                if lm:
                    items.append([len(lm.group(1).expand_tabs() if hasattr(lm.group(1), 'expand_tabs') else lm.group(1)),
                                  lm.group(2)[0].isdigit(), lm.group(3)])
                elif l.startswith(' ') and items:
                    items[-1][2] += ' ' + l.strip()
                else:
                    break
                i += 1
            out.append(render_list(items))
            continue
        para = []
        while i < n and block[i].strip() and not re.match(r'^(#{1,6}\s|```|>|\|)', block[i].strip()) \
                and not LIST_RE.match(block[i]):
            para.append(block[i].strip())
            i += 1
        out.append('<p>' + inline(' '.join(para)) + '</p>')
    return '\n'.join(out)


def render_list(items):
    html_out = []
    stack = []  # (indent, ordered)
    for indent, ordered, text in items:
        while stack and indent < stack[-1][0]:
            html_out.append('</li></%s>' % ('ol' if stack[-1][1] else 'ul'))
            stack.pop()
        if not stack or indent > stack[-1][0]:
            html_out.append('<%s>' % ('ol' if ordered else 'ul'))
            stack.append((indent, ordered))
        else:
            html_out.append('</li>')
        html_out.append('<li>' + inline(text))
    while stack:
        html_out.append('</li></%s>' % ('ol' if stack[-1][1] else 'ul'))
        stack.pop()
    return ''.join(html_out)


body = parse(lines)
m = re.search(r'(<h1[^>]*>.*?</h1>)\s*(<p>Stand:.*?</p>)\s*(<blockquote>.*?</blockquote>)', body, re.S)
if m:
    body = body.replace(m.group(0), '<section class="titel">' + m.group(1) + m.group(2) + '</section>' + m.group(3), 1)
body = re.sub(r'(<h2 id="inhalt">Inhalt</h2>)\s*(<ul>.*?</ul></li></ul>|<ul>.*?</ul>)', lambda mm: mm.group(1) + '<nav class="toc">' + mm.group(2) + '</nav>', body, count=1, flags=re.S)
title = 'Rift Manager – Game Design Document'
page = '''<!DOCTYPE html>
<html lang="de"><head><meta charset="utf-8"><title>%s</title>
<link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/katex@0.16.9/dist/katex.min.css">
<script src="https://cdn.jsdelivr.net/npm/katex@0.16.9/dist/katex.min.js"></script>
<script src="https://cdn.jsdelivr.net/npm/katex@0.16.9/dist/contrib/auto-render.min.js"></script>

<style>
@page { size: A4; margin: 18mm 16mm 20mm 16mm; @bottom-center { content: counter(page); font-family: "Segoe UI", Arial, sans-serif; font-size: 9pt; color: #666; } }
@page :first { @bottom-center { content: none; } }
h2 { break-before: page; }
nav.toc ul { list-style: none; margin: 0; padding: 0; }
nav.toc li { margin: 2pt 0; }
nav.toc > ul > li { margin-top: 6pt; font-weight: 600; }
nav.toc li li { font-weight: normal; padding-left: 14pt; font-size: 9.5pt; }
nav.toc a { color: #1d1d1f; text-decoration: none; }
nav.toc .seite { float: right; font-variant-numeric: tabular-nums; }
.titel { text-align: center; margin-top: 70mm; }
.titel h1 { border: none; font-size: 30pt; }
.titel p { font-size: 12pt; color: #555; }
a { color: #2457a6; }
body { font-family: "Segoe UI", Arial, sans-serif; font-size: 10pt; line-height: 1.45; color: #1d1d1f; }
h1 { font-size: 22pt; margin: 0 0 6pt; border-bottom: 2px solid #333; padding-bottom: 4pt; }
h2 { font-size: 15pt; margin: 18pt 0 6pt; border-bottom: 1px solid #bbb; padding-bottom: 2pt; break-after: avoid; }
h3 { font-size: 12pt; margin: 14pt 0 4pt; break-after: avoid; }
h4, h5, h6 { font-size: 10.5pt; margin: 10pt 0 3pt; break-after: avoid; }
p { margin: 4pt 0; }
table { border-collapse: collapse; width: 100%%; margin: 6pt 0; font-size: 8.8pt; page-break-inside: auto; }
tr { break-inside: avoid; }
th, td { border: 1px solid #c8c8c8; padding: 3pt 5pt; text-align: left; vertical-align: top; }
th { background: #eef0f3; }
blockquote { margin: 6pt 0; padding: 4pt 10pt; border-left: 3px solid #6b8ec2; background: #f4f7fb; }
code { font-family: Consolas, monospace; font-size: 8.8pt; background: #f1f1f1; padding: 0 2pt; border-radius: 2pt; }
pre { background: #f5f5f5; padding: 6pt 8pt; border: 1px solid #ddd; white-space: pre-wrap; font-size: 8.5pt; }
pre code { background: none; padding: 0; }
.math { margin: 6pt 0; overflow-wrap: anywhere; }
ul, ol { margin: 3pt 0 3pt 18pt; padding: 0; }
li { margin: 1.5pt 0; }
hr { border: none; border-top: 1px solid #ccc; margin: 12pt 0; }
</style></head><body>
%s
<script>
document.addEventListener("DOMContentLoaded", function () {
  if (window.renderMathInElement) {
    renderMathInElement(document.body, {delimiters: [{left: "$$", right: "$$", display: true}], throwOnError: false});
  }
});
</script>
</body></html>''' % (title, body)
import json, os
pages_file = os.path.join(os.path.dirname(dst), 'toc_pages.json')
pages = json.load(open(pages_file, encoding='utf-8')) if os.path.exists(pages_file) else {}
def add_num(mm):
    return '<a href="#%s">%s<span class="seite">%s</span></a>' % (mm.group(1), mm.group(2), pages.get(mm.group(1), '999'))
nav_start = page.find('<nav class="toc">')
nav_end = page.find('</nav>', nav_start)
if nav_start >= 0:
    page = page[:nav_start] + re.sub(r'<a href="#([^"]+)">(.*?)</a>', add_num, page[nav_start:nav_end]) + page[nav_end:]
open(dst, 'w', encoding='utf-8').write(page)
print('ok', len(body))

