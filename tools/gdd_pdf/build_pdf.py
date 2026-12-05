"""Erzeugt docs/GDD.pdf aus docs/GDD.md mit Inhaltsverzeichnis und Seitenzahlen.

Aufruf (aus dem Repo-Root): python tools/gdd_pdf/build_pdf.py

Ablauf: Markdown -> HTML (md2html.py), mit Microsoft Edge im Hintergrund als PDF
drucken, aus den Sprungzielen der PDF die Seite jeder Überschrift lesen
(pdf_dests.py), Seitenzahlen ins Inhaltsverzeichnis eintragen und erneut drucken.
Seitenzahlen in der Fußzeile kommen aus CSS (@page). Formeln setzt KaTeX, das beim
Drucken aus dem Netz geladen wird (ohne Netz bleiben sie als LaTeX-Text stehen).
Zwischendateien liegen in einem Temp-Ordner.
"""
import json
import os
import subprocess
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(ROOT, 'docs', 'GDD.md')
OUT = os.path.join(ROOT, 'docs', 'GDD.pdf')
EDGE_PATHS = [
    r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
    r'C:\Program Files\Microsoft\Edge\Application\msedge.exe',
]


def edge() -> str:
    for p in EDGE_PATHS:
        if os.path.exists(p):
            return p
    sys.exit('Microsoft Edge nicht gefunden (Pfad in EDGE_PATHS ergänzen).')


def html(work: str) -> str:
    target = os.path.join(work, 'GDD.html')
    subprocess.run([sys.executable, os.path.join(HERE, 'md2html.py'), SRC, target], check=True)
    return target


def print_pdf(work: str, page: str, pdf: str) -> None:
    if os.path.exists(pdf):
        os.remove(pdf)
    subprocess.run([edge(), '--headless=new', '--disable-gpu', '--no-pdf-header-footer',
                    '--user-data-dir=' + os.path.join(work, 'edge'), '--virtual-time-budget=20000',
                    '--print-to-pdf=' + pdf, 'file:///' + page.replace(os.sep, '/')], check=True, timeout=300)
    # msedge.exe kann zurückkehren, bevor der Druck fertig ist: warten, bis die Datei
    # existiert und ihre Größe sich nicht mehr ändert.
    last = -1
    for _ in range(300):
        if os.path.exists(pdf):
            size = os.path.getsize(pdf)
            if size > 0 and size == last:
                return
            last = size
        time.sleep(1)
    sys.exit('Edge hat keine PDF geschrieben.')


def main() -> None:
    with tempfile.TemporaryDirectory() as work:
        page = html(work)                                   # Inhaltsverzeichnis mit Platzhaltern
        first = os.path.join(work, 'pass1.pdf')
        print_pdf(work, page, first)
        pages = os.path.join(work, 'toc_pages.json')
        subprocess.run([sys.executable, os.path.join(HERE, 'pdf_dests.py'), first, pages], check=True)
        page = html(work)                                   # jetzt mit Seitenzahlen
        print_pdf(work, page, OUT)
        check = os.path.join(work, 'check.json')
        subprocess.run([sys.executable, os.path.join(HERE, 'pdf_dests.py'), OUT, check], check=True)
        a = json.load(open(pages, encoding='utf-8'))
        b = json.load(open(check, encoding='utf-8'))
        moved = [k for k in a if a[k] != b.get(k)]
        if moved:
            print('Warnung: Seitenzahlen verschoben bei', ', '.join(moved[:5]))
    print('Fertig:', OUT)


if __name__ == '__main__':
    main()
