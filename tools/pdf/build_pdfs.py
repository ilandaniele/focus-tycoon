"""Builds the printable PDFs sold with Focus Tycoon.

Usage: python tools/pdf/build_pdfs.py [lang]   (default: de)
Output: build/pdf/<lang>/*.pdf
"""
import importlib
import sys
from pathlib import Path

from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from reportlab.lib.colors import HexColor
from reportlab.lib.pagesizes import A4, landscape
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.units import mm
from reportlab.lib.utils import simpleSplit
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont as PdfFont
from reportlab.pdfgen.canvas import Canvas
from reportlab.platypus import KeepTogether, PageBreak, Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle

ROOT = Path(__file__).resolve().parents[2]
FONT_SOURCE = ROOT / "assets/fonts/Nunito.ttf"
FONT_WEIGHTS = {"Nunito": 600, "Nunito-Bold": 800}

CREAM = HexColor("#FFF8EC")
SAND = HexColor("#EFE2C8")
SAND_DARK = HexColor("#E2D2B3")
INK = HexColor("#3D3A35")
MUTED = HexColor("#8A8275")
CORAL = HexColor("#F08A6C")
LEAF = HexColor("#5FAF7A")

MARGIN = 18 * mm
BLOCK_CIRCLES = 6


def register_fonts(cache_dir: Path) -> None:
    cache_dir.mkdir(parents=True, exist_ok=True)
    for name, weight in FONT_WEIGHTS.items():
        path = cache_dir / f"{name}.ttf"
        if not path.exists():
            instance = instantiateVariableFont(TTFont(FONT_SOURCE), {"wght": weight})
            for name_id in (1, 3, 4, 6):
                instance["name"].setName(name, name_id, 3, 1, 0x409)
            instance.save(path)
        pdfmetrics.registerFont(PdfFont(name, str(path)))
    pdfmetrics.registerFontFamily("Nunito", normal="Nunito", bold="Nunito-Bold", italic="Nunito", boldItalic="Nunito-Bold")


def styles() -> dict:
    base = ParagraphStyle("body", fontName="Nunito", fontSize=11, leading=16.5, textColor=INK, spaceAfter=7)
    return {
        "title": ParagraphStyle("title", base, fontName="Nunito-Bold", fontSize=34, leading=40, spaceAfter=10),
        "subtitle": ParagraphStyle("subtitle", base, fontSize=15, leading=21, textColor=MUTED),
        "h1": ParagraphStyle("h1", base, fontName="Nunito-Bold", fontSize=17, leading=22, textColor=LEAF, spaceBefore=14, spaceAfter=6),
        "body": base,
        "item": ParagraphStyle("item", base, leftIndent=14, bulletIndent=0, bulletFontName="Nunito-Bold", bulletColor=LEAF),
        "check": ParagraphStyle("check", base, leftIndent=16, bulletIndent=0, bulletFontName="ZapfDingbats", bulletFontSize=10, bulletColor=LEAF),
        "closing": ParagraphStyle("closing", base, fontName="Nunito-Bold", fontSize=13, textColor=CORAL, spaceBefore=16),
    }


def footer(canvas: Canvas, doc, text: str) -> None:
    canvas.saveState()
    canvas.setFont("Nunito", 8.5)
    canvas.setFillColor(MUTED)
    canvas.drawString(MARGIN, 10 * mm, text)
    canvas.drawRightString(doc.pagesize[0] - MARGIN, 10 * mm, str(doc.page))
    canvas.restoreState()


def cover(canvas: Canvas, doc) -> None:
    width, height = doc.pagesize
    canvas.saveState()
    canvas.setFillColor(CREAM)
    canvas.rect(0, 0, width, height, stroke=0, fill=1)
    canvas.setFillColor(LEAF)
    canvas.rect(0, height - 14 * mm, width, 14 * mm, stroke=0, fill=1)
    canvas.restoreState()


def section(title: str, paragraphs: list, st: dict) -> list:
    flow = [Paragraph(title, st["h1"])]
    flow += [Paragraph(text, st["body"]) for text in paragraphs]
    return [KeepTogether(flow[:2])] + flow[2:]


def bullet_list(items: list, st: dict) -> list:
    return [Paragraph(text, st["item"], bulletText="•") for text in items]


def checklist(items: list, st: dict) -> list:
    return [Paragraph(text, st["check"], bulletText="o") for text in items]


def title_page(content: dict, st: dict) -> list:
    return [Spacer(1, 70 * mm), Paragraph(content["title"], st["title"]), Paragraph(content["subtitle"], st["subtitle"]), PageBreak()]


def build_document(path: Path, story: list, footer_text: str) -> None:
    doc = SimpleDocTemplate(str(path), pagesize=A4, leftMargin=MARGIN, rightMargin=MARGIN, topMargin=MARGIN, bottomMargin=20 * mm)
    doc.build(story, onFirstPage=cover, onLaterPages=lambda canvas, d: footer(canvas, d, footer_text))


def build_guide(content: dict, out_dir: Path, footer_text: str) -> None:
    st = styles()
    story = title_page(content, st)
    for title, paragraphs in content["sections"]:
        story += section(title, paragraphs, st)
    story += [Paragraph(content["checklist_title"], st["h1"])]
    story += checklist(content["checklist"], st)
    story += [Paragraph(content["closing"], st["closing"])]
    build_document(out_dir / content["file"], story, footer_text)


def build_exam_guide(content: dict, out_dir: Path, footer_text: str) -> None:
    st = styles()
    story = title_page(content, st)
    for title, paragraphs in content["sections"]:
        story += section(title, paragraphs, st)
    story += [Paragraph(content["days_title"], st["h1"]), day_table(content["days"])]
    story += [Paragraph(content["tips_title"], st["h1"])]
    story += bullet_list(content["tips"], st)
    story += [Paragraph(content["closing"], st["closing"])]
    build_document(out_dir / content["file"], story, footer_text)


def day_table(days: list) -> Table:
    cell = ParagraphStyle("cell", fontName="Nunito", fontSize=10.5, leading=15, textColor=INK)
    label = ParagraphStyle("label", cell, fontName="Nunito-Bold", textColor=LEAF)
    rows = [[Paragraph(day, label), Paragraph(text, cell)] for day, text in days]
    table = Table(rows, colWidths=[22 * mm, None])
    table.setStyle(TableStyle([
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("LINEBELOW", (0, 0), (-1, -2), 0.6, SAND_DARK),
        ("TOPPADDING", (0, 0), (-1, -1), 7),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 7),
    ]))
    return table


def heading(canvas: Canvas, x: float, y: float, text: str, size: float = 22) -> None:
    canvas.setFont("Nunito-Bold", size)
    canvas.setFillColor(INK)
    canvas.drawString(x, y, text)


def label(canvas: Canvas, x: float, y: float, text: str, color=MUTED, size: float = 9.5) -> None:
    canvas.setFont("Nunito-Bold", size)
    canvas.setFillColor(color)
    canvas.drawString(x, y, text)


def write_line(canvas: Canvas, x: float, y: float, width: float) -> None:
    canvas.setStrokeColor(SAND_DARK)
    canvas.setLineWidth(0.7)
    canvas.line(x, y, x + width, y)


def block_circles(canvas: Canvas, x: float, y: float, count: int = BLOCK_CIRCLES, radius: float = 2.6 * mm) -> None:
    canvas.setStrokeColor(LEAF)
    canvas.setLineWidth(1)
    for index in range(count):
        canvas.circle(x + radius + index * radius * 2.8, y, radius, stroke=1, fill=0)


def panel(canvas: Canvas, x: float, y: float, width: float, height: float) -> None:
    canvas.setFillColor(CREAM)
    canvas.setStrokeColor(SAND)
    canvas.roundRect(x, y, width, height, 4 * mm, stroke=1, fill=1)


def build_weekly_planner(content: dict, out_dir: Path, footer_text: str) -> None:
    width, height = landscape(A4)
    canvas = Canvas(str(out_dir / content["file"]), pagesize=(width, height))
    margin = 12 * mm
    top = height - margin
    heading(canvas, margin, top - 8 * mm, content["title"])
    label(canvas, width - margin - 75 * mm, top - 7 * mm, content["week_label"])
    write_line(canvas, width - margin - 50 * mm, top - 8 * mm, 50 * mm)
    goal_top = top - 15 * mm
    panel(canvas, margin, goal_top - 13 * mm, width - 2 * margin, 13 * mm)
    label(canvas, margin + 4 * mm, goal_top - 8 * mm, content["goal_label"], LEAF, 10.5)

    grid_top = goal_top - 18 * mm
    review_height = 34 * mm
    grid_bottom = margin + review_height + 5 * mm
    label_width = 30 * mm
    column = (width - 2 * margin - label_width) / len(content["days"])
    row_weights = [1, 1.6, 0.6, 1.2]
    header = 8 * mm
    unit = (grid_top - grid_bottom - header) / sum(row_weights)

    for index, day in enumerate(content["days"]):
        x = margin + label_width + index * column
        canvas.setFillColor(SAND)
        canvas.roundRect(x + 1, grid_top - header, column - 2, header, 2 * mm, stroke=0, fill=1)
        label(canvas, x + 3 * mm, grid_top - 5.5 * mm, day, INK, 10)
    y = grid_top - header
    for row_name, weight in zip(content["rows"], row_weights):
        row_height = unit * weight
        for line_index, line in enumerate(simpleSplit(row_name, "Nunito-Bold", 9, label_width - 3 * mm)):
            label(canvas, margin, y - 6 * mm - line_index * 4 * mm, line, LEAF, 9)
        for index in range(len(content["days"])):
            x = margin + label_width + index * column
            if row_name == content["rows"][2]:
                block_circles(canvas, x + 2.5 * mm, y - row_height / 2, 5, 2.2 * mm)
        write_line(canvas, margin, y - row_height, width - 2 * margin)
        y -= row_height
    canvas.setStrokeColor(SAND_DARK)
    for index in range(len(content["days"]) + 1):
        x = margin + label_width + index * column
        canvas.line(x, grid_top - header, x, grid_bottom)

    panel(canvas, margin, margin, width - 2 * margin, review_height)
    label(canvas, margin + 4 * mm, margin + review_height - 7 * mm, content["review_title"], LEAF, 10.5)
    half = (width - 2 * margin - 8 * mm) / 2
    for index, prompt in enumerate(content["review"]):
        x = margin + 4 * mm + (index % 2) * half
        row_y = margin + review_height - 15 * mm - (index // 2) * 10 * mm
        label(canvas, x, row_y, prompt, MUTED, 9)
        write_line(canvas, x + 42 * mm, row_y - 1, half - 48 * mm)
    canvas.setFont("Nunito", 7.5)
    canvas.setFillColor(MUTED)
    canvas.drawRightString(width - margin, 5 * mm, footer_text)
    canvas.save()


def build_daily_sheet(content: dict, out_dir: Path, footer_text: str) -> None:
    width, height = A4
    canvas = Canvas(str(out_dir / content["file"]), pagesize=A4)
    x = MARGIN
    inner = width - 2 * MARGIN
    y = height - MARGIN - 10 * mm
    heading(canvas, x, y, content["title"], 24)
    label(canvas, x + inner - 60 * mm, y, content["date_label"])
    write_line(canvas, x + inner - 45 * mm, y - 1, 45 * mm)

    y -= 14 * mm
    goal_height = 38 * mm
    for goal in content["goals"]:
        panel(canvas, x, y - goal_height, inner, goal_height)
        label(canvas, x + 5 * mm, y - 8 * mm, goal, LEAF, 11)
        write_line(canvas, x + 5 * mm, y - 18 * mm, inner - 10 * mm)
        write_line(canvas, x + 5 * mm, y - 26 * mm, inner - 10 * mm)
        label(canvas, x + 5 * mm, y - 34 * mm, content["blocks_label"])
        block_circles(canvas, x + 22 * mm, y - 33 * mm)
        y -= goal_height + 6 * mm

    label(canvas, x, y - 4 * mm, content["distractions_title"], CORAL, 11)
    canvas.setFont("Nunito", 9)
    canvas.setFillColor(MUTED)
    canvas.drawString(x, y - 10 * mm, content["distractions_hint"])
    y -= 18 * mm
    for _ in range(4):
        write_line(canvas, x, y, inner)
        y -= 8 * mm

    y -= 4 * mm
    closing_height = len(content["closing"]) * 11 * mm + 10 * mm
    panel(canvas, x, y - closing_height, inner, closing_height)
    label(canvas, x + 5 * mm, y - 8 * mm, content["closing_title"], LEAF, 11)
    row_y = y - 17 * mm
    for prompt in content["closing"]:
        label(canvas, x + 5 * mm, row_y, prompt, MUTED, 9.5)
        write_line(canvas, x + 55 * mm, row_y - 1, inner - 60 * mm)
        row_y -= 11 * mm
    canvas.setFont("Nunito", 7.5)
    canvas.drawRightString(width - MARGIN, 8 * mm, footer_text)
    canvas.save()


def main() -> None:
    lang = sys.argv[1] if len(sys.argv) > 1 else "de"
    content = importlib.import_module(f"content_{lang}")
    out_dir = ROOT / "build/pdf" / lang
    out_dir.mkdir(parents=True, exist_ok=True)
    register_fonts(ROOT / "build/pdf/fonts")
    build_guide(content.GUIDE, out_dir, content.FOOTER)
    build_exam_guide(content.EXAM_GUIDE, out_dir, content.FOOTER)
    build_weekly_planner(content.WEEKLY_PLANNER, out_dir, content.FOOTER)
    build_daily_sheet(content.DAILY_SHEET, out_dir, content.FOOTER)
    print(f"PDFs in {out_dir}")


if __name__ == "__main__":
    main()
