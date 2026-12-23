"""Turn explanation_md into simple blocks the PDF renderer can lay out.

Block text keeps **bold** and is safe for fpdf2's multi_cell(markdown=True): other markup is removed and
literal "--", "__" and "~~" (fpdf2 markers) are escaped.
"""

import re
from typing import NamedTuple


class Block(NamedTuple):
    kind: str  # "heading" (level 1-3), "item" (text starts with "•" or "3."), "para"
    text: str
    level: int


_HEADING = re.compile(r"^(#{1,3})\s+(.*)$")
_BULLET = re.compile(r"^[-*+]\s+(.*)$")
_NUMBER = re.compile(r"^(\d+)[.)]\s+(.*)$")
_LINK = re.compile(r"\[([^\]]+)\]\([^)]*\)")
_STAR_ITALIC = re.compile(r"(?<!\*)\*(?!\*)([^*]+?)(?<!\*)\*(?!\*)")
_UNDERSCORE_ITALIC = re.compile(r"(?<![\w_])_(?!_)([^_]+?)(?<!_)_(?![\w_])")


def _inline(text: str) -> str:
    text = _LINK.sub(r"\1", text)
    text = text.replace("`", "")
    text = _STAR_ITALIC.sub(r"\1", text)
    text = _UNDERSCORE_ITALIC.sub(r"\1", text)
    for marker in ("--", "__", "~~"):
        text = text.replace(marker, "\\" + marker)
    return text.strip()


def md_to_blocks(md: str) -> list[Block]:
    blocks: list[Block] = []
    para: list[str] = []

    def flush() -> None:
        if para:
            blocks.append(Block("para", _inline(" ".join(para)), 0))
            para.clear()

    for raw in md.splitlines():
        line = raw.strip()
        if not line:
            flush()
            continue
        if m := _HEADING.match(line):
            flush()
            # Headings print bold already, and fpdf2's ** would toggle bold off.
            blocks.append(Block("heading", _inline(m.group(2).replace("**", "")), len(m.group(1))))
        elif m := _BULLET.match(line):
            flush()
            blocks.append(Block("item", f"•  {_inline(m.group(1))}", 0))
        elif m := _NUMBER.match(line):
            flush()
            blocks.append(Block("item", f"{m.group(1)}. {_inline(m.group(2))}", 0))
        else:
            para.append(line)
    flush()
    return blocks
