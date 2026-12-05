"""Liest die benannten Sprungziele (Named Destinations) einer Chrome/Edge-PDF und schreibt
id -> Seitennummer als JSON (Teil von build_pdf.py).

Aufruf: python pdf_dests.py <Datei.pdf> <Ausgabe.json>
"""
import json, re, sys, zlib
data = open(sys.argv[1], 'rb').read()
objs = {}
for m in re.finditer(rb'(\d+) 0 obj(.*?)endobj', data, re.S):
    objs[int(m.group(1))] = m.group(2)
# Objektströme entpacken
for num, body in list(objs.items()):
    if b'/Type /ObjStm' in body or b'/Type/ObjStm' in body:
        sm = re.search(rb'stream\r?\n(.*)endstream', body, re.S)
        n = int(re.search(rb'/N (\d+)', body).group(1)); first = int(re.search(rb'/First (\d+)', body).group(1))
        raw = zlib.decompress(sm.group(1).rstrip(b'\r\n'))
        head = raw[:first].split()
        for i in range(n):
            onum = int(head[2*i]); off = int(head[2*i+1])
            nxt = int(head[2*i+3]) if i+1 < n else len(raw) - first
            objs[onum] = raw[first+off:first+nxt]
# Seitenreihenfolge
def kids(num):
    body = objs[num]
    if b'/Type /Pages' in body or b'/Type/Pages' in body:
        out = []
        k = re.search(rb'/Kids\s*\[(.*?)\]', body, re.S).group(1)
        for ref in re.findall(rb'(\d+) 0 R', k):
            out += kids(int(ref))
        return out
    return [num]
cat = next(n for n, b in objs.items() if re.search(rb'/Type\s*/Catalog', b))
root_pages = int(re.search(rb'/Pages (\d+) 0 R', objs[cat]).group(1))
order = kids(root_pages)
pageno = {p: i + 1 for i, p in enumerate(order)}
def decode_name(b):
    out = bytearray(); i = 0
    while i < len(b):
        c = b[i]
        if c == 0x5c and i + 1 < len(b):
            n = b[i+1:i+4]
            if len(n) == 3 and all(48 <= x <= 55 for x in n):
                out.append(int(n, 8)); i += 4; continue
            out.append(b[i+1]); i += 2; continue
        out.append(c); i += 1
    try:
        return out.decode('utf-8')
    except UnicodeDecodeError:
        return out.decode('latin-1')
dests = {}
for num, body in objs.items():
    for m in re.finditer(rb'\(([^()]*)\)\s*\[\s*(\d+) 0 R', body):
        name = decode_name(m.group(1)); page = int(m.group(2))
        if page in pageno:
            dests[name] = pageno[page]
    for m in re.finditer(rb'/([^\s/\[\]()<>]+)\s*\[\s*(\d+) 0 R\s*/XYZ', body):
        page = int(m.group(2))
        if page in pageno:
            dests.setdefault(m.group(1).decode('latin-1'), pageno[page])
print('Seiten', len(order), 'Ziele', len(dests))
json.dump(dests, open(sys.argv[2], 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
# Namen wie "vertr#25C3#25A4ge" (PDF-Name mit %-Kodierung) zurückwandeln
import urllib.parse
fixed = {urllib.parse.unquote(k.replace('#25', '%')): v for k, v in dests.items()}
json.dump(fixed, open(sys.argv[2], 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
