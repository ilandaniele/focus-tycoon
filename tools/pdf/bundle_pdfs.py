"""Merges the per-language PDFs into one file per store product, with a clickable language index.

Usage: python tools/pdf/build_pdfs.py en|es|de, then python tools/pdf/bundle_pdfs.py
Output: build/pdf/bundles/*.pdf
"""
import importlib
from io import BytesIO
from pathlib import Path

from pypdf import PdfReader, PdfWriter
from pypdf.annotations import Link
from reportlab.lib.pagesizes import A4
from reportlab.lib.units import mm
from reportlab.pdfgen.canvas import Canvas

from build_pdfs import CORAL, CREAM, INK, LEAF, MARGIN, MUTED, ROOT, SAND, register_fonts

LANGUAGES = [("en", "English"), ("es", "Español"), ("de", "Deutsch")]
ROW_HEIGHT = 30 * mm
FIRST_ROW_TOP = A4[1] - 95 * mm

BUNDLES = [
    {
        "file": "focus-tycoon-focus-guide.pdf",
        "title": "Focus Guide",
        "subtitle": "Choose your language · Elige tu idioma · Wähle deine Sprache",
        "parts": ["GUIDE"],
    },
    {
        "file": "focus-tycoon-pdf-guides.pdf",
        "title": "PDF Guides",
        "subtitle": "Choose your language · Elige tu idioma · Wähle deine Sprache",
        "parts": ["GUIDE", "EXAM_GUIDE", "WEEKLY_PLANNER", "DAILY_SHEET"],
    },
]


def language_files(lang: str, parts: list) -> list:
    content = importlib.import_module(f"content_{lang}")
    return [ROOT / "build/pdf" / lang / getattr(content, part)["file"] for part in parts]


def row_rect(index: int) -> tuple:
    top = FIRST_ROW_TOP - index * (ROW_HEIGHT + 6 * mm)
    return MARGIN, top - ROW_HEIGHT, A4[0] - MARGIN, top


def index_page(bundle: dict, start_pages: list) -> PdfReader:
    buffer = BytesIO()
    canvas = Canvas(buffer, pagesize=A4)
    width, height = A4
    canvas.setFillColor(CREAM)
    canvas.rect(0, 0, width, height, stroke=0, fill=1)
    canvas.setFillColor(LEAF)
    canvas.setFont("Nunito-Bold", 13)
    canvas.drawString(MARGIN, height - 40 * mm, "Focus Tycoon")
    canvas.setFillColor(INK)
    canvas.setFont("Nunito-Bold", 34)
    canvas.drawString(MARGIN, height - 55 * mm, bundle["title"])
    canvas.setFillColor(MUTED)
    canvas.setFont("Nunito", 13)
    canvas.drawString(MARGIN, height - 67 * mm, bundle["subtitle"])
    for index, ((_, name), page) in enumerate(zip(LANGUAGES, start_pages)):
        left, bottom, right, top = row_rect(index)
        canvas.setFillColor(SAND)
        canvas.roundRect(left, bottom, right - left, top - bottom, 5 * mm, stroke=0, fill=1)
        canvas.setFillColor(INK)
        canvas.setFont("Nunito-Bold", 22)
        canvas.drawString(left + 10 * mm, bottom + 11 * mm, name)
        canvas.setFillColor(CORAL)
        canvas.setFont("Nunito-Bold", 14)
        canvas.drawRightString(right - 10 * mm, bottom + 12 * mm, f"p. {page + 1}")
    canvas.save()
    buffer.seek(0)
    return PdfReader(buffer)


def build_bundle(bundle: dict, out_dir: Path) -> int:
    sections = [(name, language_files(lang, bundle["parts"])) for lang, name in LANGUAGES]
    start_pages, next_page = [], 1
    for _, files in sections:
        start_pages.append(next_page)
        next_page += sum(len(PdfReader(path).pages) for path in files)
    writer = PdfWriter()
    writer.append(index_page(bundle, start_pages))
    for _, files in sections:
        for path in files:
            writer.append(PdfReader(path))
    for index, ((name, _), page) in enumerate(zip(sections, start_pages)):
        writer.add_annotation(page_number=0, annotation=Link(rect=row_rect(index), target_page_index=page))
        writer.add_outline_item(name, page)
    writer.add_metadata({"/Title": f"Focus Tycoon · {bundle['title']}"})
    with open(out_dir / bundle["file"], "wb") as output:
        writer.write(output)
    return next_page


def main() -> None:
    register_fonts(ROOT / "build/pdf/fonts")
    out_dir = ROOT / "build/pdf/bundles"
    out_dir.mkdir(parents=True, exist_ok=True)
    for bundle in BUNDLES:
        print(f"{bundle['file']}: {build_bundle(bundle, out_dir)} pages")


if __name__ == "__main__":
    main()
