"""Render a stored analysis (docs/analysis-schema.md) to a PDF.

Labels follow `lang`; free text follows the analysis's `contract_language`. Never log any field.
"""

import re
import secrets
from pathlib import Path

from fpdf import FPDF
from fpdf.enums import AccessPermission, EncryptionMethod

from .labels import enum_label, t
from .markdown import md_to_blocks

_FONTS = Path(__file__).resolve().parent.parent / "fonts"
_FAMILY = "Tajawal"
_LANGS = ("en", "ar")

_TEXT = (25, 28, 30)
_MUTED = (67, 70, 84)
_PRIMARY = (34, 80, 209)
# (foreground, container) from the app's light risk palette.
_RISK = {
    "safe": ((21, 128, 61), (209, 250, 229)),
    "caution": ((146, 64, 14), (254, 243, 199)),
    "danger": ((185, 28, 28), (254, 226, 226)),
}

_LINE = 6.5

# In RTL text the bidi algorithm turns digits after Arabic letters into Arabic numbers, and "-" does not join
# those, so 2027-01-31 would show as 31-01-2027. Isolate such runs as LTR (LRI ... PDI, invisible).
_LTR_NUMBER_RUN = re.compile(r"[0-9]+(?:[-+][0-9]+)+")


def _align(lang: str) -> str:
    return "R" if lang == "ar" else "L"


def _direction(lang: str) -> str:
    return "rtl" if lang == "ar" else "ltr"


class _Report(FPDF):
    def __init__(self, lang: str):
        super().__init__(format="A4")
        self.lang = lang
        self.add_font(_FAMILY, "", str(_FONTS / "Tajawal-Regular.ttf"))
        self.add_font(_FAMILY, "B", str(_FONTS / "Tajawal-Bold.ttf"))
        self.set_auto_page_break(True, margin=22)
        self.set_margins(18, 18, 18)

    def write_text(self, text: str, lang: str, *, size: float = 11, bold: bool = False,
                   color: tuple[int, int, int] = _TEXT, markdown: bool = False, h: float = _LINE) -> None:
        if lang == "ar":
            text = _LTR_NUMBER_RUN.sub(lambda m: f"\u2066{m.group(0)}\u2069", text)
        self.set_text_shaping(True, direction=_direction(lang))
        self.set_font(_FAMILY, "B" if bold else "", size)
        self.set_text_color(*color)
        self.multi_cell(0, h, text, align=_align(lang), markdown=markdown, new_x="LMARGIN", new_y="NEXT")

    def footer(self) -> None:
        self.set_y(-18)
        self.write_text(t(self.lang, "disclaimer"), self.lang, size=8, color=_MUTED, h=4)
        self.write_text(t(self.lang, "page").format(n=self.page_no()), self.lang, size=8, color=_MUTED, h=4)


def _section(pdf: _Report, key: str) -> None:
    pdf.ln(4)
    pdf.write_text(t(pdf.lang, key), pdf.lang, size=13, bold=True, color=_PRIMARY, h=8)


def _field(pdf: _Report, key: str, value: str) -> None:
    pdf.write_text(f"{t(pdf.lang, key)}: {value}", pdf.lang)


def _risk_badge(pdf: _Report, level: str) -> None:
    fg, bg = _RISK[level]
    label = enum_label(pdf.lang, "risk_level", level)
    field_label = f"{t(pdf.lang, 'risk_level')}:"
    pdf.set_text_shaping(True, direction=_direction(pdf.lang))
    pdf.set_font(_FAMILY, "", 11)
    pdf.set_text_color(*_TEXT)
    label_w = pdf.get_string_width(field_label) + 2
    pdf.set_font(_FAMILY, "B", 11)
    badge_w = pdf.get_string_width(label) + 8
    if pdf.lang == "ar":
        pdf.set_x(pdf.w - pdf.r_margin - label_w - badge_w - 2)
        _badge(pdf, label, badge_w, fg, bg)
        pdf.set_x(pdf.get_x() + 2)
        pdf.set_font(_FAMILY, "", 11)
        pdf.set_text_color(*_TEXT)
        pdf.cell(label_w, 8, field_label, align="R")
    else:
        pdf.set_font(_FAMILY, "", 11)
        pdf.cell(label_w, 8, field_label)
        pdf.set_x(pdf.get_x() + 2)
        _badge(pdf, label, badge_w, fg, bg)
    pdf.ln(10)


def _badge(pdf: _Report, label: str, w: float, fg, bg) -> None:
    pdf.set_font(_FAMILY, "B", 11)
    pdf.set_fill_color(*bg)
    pdf.set_text_color(*fg)
    pdf.cell(w, 8, label, align="C", fill=True)


def _favors(pdf: _Report, analysis: dict) -> str | None:
    favors = analysis["party_balance"]["favors"]
    if favors == "balanced":
        return t(pdf.lang, "balanced")
    parties = analysis["parties"]
    if isinstance(favors, int) and not isinstance(favors, bool) and 0 <= favors < len(parties):
        return parties[favors]["role"]
    return None  # unknown index: print the reason only


def render_analysis_pdf(analysis: dict, lang: str) -> bytes:
    if lang not in _LANGS:
        raise ValueError("unsupported lang")
    content = analysis["contract_language"]
    pdf = _Report(lang)
    pdf.add_page()

    pdf.write_text(t(lang, "report_title"), lang, size=18, bold=True, color=_PRIMARY, h=10)
    pdf.write_text(analysis["contract_title"], content, size=15, bold=True, h=9)
    pdf.ln(2)
    _field(pdf, "contract_type", enum_label(lang, "contract_type", analysis["contract_type"]))
    if analysis.get("user_side"):
        _field(pdf, "user_side", analysis["user_side"])
    pdf.ln(1)
    _risk_badge(pdf, analysis["risk_level"])

    _section(pdf, "summary")
    pdf.write_text(analysis["summary"], content)

    _section(pdf, "parties")
    for party in analysis["parties"]:
        pdf.write_text(party["role"], content, bold=True)
        pdf.write_text(party["description"], content, color=_MUTED)

    _section(pdf, "party_balance")
    favored = _favors(pdf, analysis)
    if favored is not None:
        _field(pdf, "favors", favored)
    pdf.write_text(analysis["party_balance"]["reason"], content, color=_MUTED)

    _section(pdf, "flagged_clauses")
    if not analysis["flagged_clauses"]:
        pdf.write_text(t(lang, "none_flagged"), lang)
    for clause in analysis["flagged_clauses"]:
        pdf.ln(2)
        pdf.write_text(clause["title"], content, bold=True, size=12)
        pdf.write_text(
            f"{t(lang, 'severity')}: {enum_label(lang, 'severity', clause['severity'])}   ·   "
            f"{t(lang, 'category')}: {enum_label(lang, 'category', clause['category'])}",
            lang, size=10, color=_MUTED)
        for key in ("quote", "issue", "suggestion"):
            pdf.write_text(t(lang, key), lang, bold=True, size=10)
            pdf.write_text(clause[key], content, color=_MUTED if key == "quote" else _TEXT)

    _section(pdf, "key_dates")
    if not analysis["key_dates"]:
        pdf.write_text(t(lang, "no_dates"), lang)
    for item in analysis["key_dates"]:
        pdf.write_text(f"{item['label']}: {item['date']} ({enum_label(lang, 'kind', item['kind'])})", content)

    _section(pdf, "explanation")
    for block in md_to_blocks(analysis["explanation_md"]):
        if block.kind == "heading":
            pdf.ln(1)
            pdf.write_text(block.text, content, bold=True, size={1: 14, 2: 13, 3: 12}[block.level], markdown=True)
        elif block.kind == "bullet":
            pdf.write_text(f"•  {block.text}", content, markdown=True)
        elif block.kind == "number":
            pdf.write_text(f"{block.level}. {block.text}", content, markdown=True)
        else:
            pdf.write_text(block.text, content, markdown=True)
            pdf.ln(1)

    # Read-only: no form fields, and only print + copy allowed. Empty user password: opens without one.
    pdf.set_encryption(
        owner_password=secrets.token_urlsafe(24),
        user_password="",
        encryption_method=EncryptionMethod.AES_128,
        permissions=AccessPermission.PRINT_LOW_RES | AccessPermission.PRINT_HIGH_RES | AccessPermission.COPY,
    )
    return bytes(pdf.output())
