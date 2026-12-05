# GDD als PDF

Erzeugt `docs/GDD.pdf` aus `docs/GDD.md`: Titelseite, Inhaltsverzeichnis mit Seitenzahlen, jedes Kapitel auf einer neuen Seite, Seitenzahlen in der Fußzeile, Formeln gesetzt.

## Aufruf

Aus dem Repo-Ordner:

```powershell
python tools/gdd_pdf/build_pdf.py
```

Dauert etwa eine halbe Minute. Am Ende steht „Fertig“ mit dem Pfad der PDF.

## Voraussetzungen

- Python 3 (ohne zusätzliche Pakete)
- Microsoft Edge (druckt im Hintergrund; Pfad in `build_pdf.py`, Liste `EDGE_PATHS`)
- Internet für die Formeln: KaTeX wird beim Drucken von cdn.jsdelivr.net geladen. Ohne Netz stehen die Formeln als LaTeX-Text in der PDF.

## Ablauf

1. `md2html.py` wandelt das Markdown in HTML um (Überschriften mit Ankern, Tabellen, Zitate, Listen, Codeblöcke, LaTeX-Blöcke).
2. Edge druckt eine erste PDF; im Inhaltsverzeichnis stehen dabei Platzhalter.
3. `pdf_dests.py` liest aus den Sprungzielen dieser PDF, auf welcher Seite jede Überschrift steht.
4. Das HTML wird mit den echten Seitenzahlen neu erzeugt und noch einmal gedruckt.
5. Zum Schluss prüft das Skript, ob sich keine Seitenzahl verschoben hat, sonst gibt es eine Warnung aus.

Zwischendateien landen in einem temporären Ordner.

## Grenzen

Der Markdown-Wandler kann nur, was das GDD nutzt: keine Bilder, keine Inline-Formeln, keine verschachtelten Zitate. Kommt so etwas dazu, muss `md2html.py` erweitert werden.
