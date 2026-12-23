from app.features.pdf.services.markdown import Block, md_to_blocks


def test_headings_lists_paragraphs():
    md = "# Title\n\nFirst line\nsame para\n\n- a\n* b\n1. one\n2. two\n### Small"
    assert md_to_blocks(md) == [
        Block("heading", "Title", 1), Block("para", "First line same para", 0),
        Block("item", "•  a", 0), Block("item", "•  b", 0),
        Block("item", "1. one", 0), Block("item", "2. two", 0), Block("heading", "Small", 3)]


def test_bold_kept_other_markup_stripped():
    assert md_to_blocks("**Key** point with *stress*, `code` and [link](http://x)") == [
        Block("para", "**Key** point with stress, code and link", 0)]


def test_dashes_and_underscores_stay_literal():
    [b] = md_to_blocks("Notice -- 30 days, file a__b")
    assert b.text == "Notice \\-- 30 days, file a\\__b"


def test_arabic_passes_through():
    assert md_to_blocks("## الشروط\n- بند **مهم**") == [
        Block("heading", "الشروط", 2), Block("item", "•  بند **مهم**", 0)]


def test_empty():
    assert md_to_blocks("") == []


def test_tildes_stay_literal():
    # fpdf2 2.9.0 also treats ~~ as strikethrough markup.
    [b] = md_to_blocks("range 5~~10")
    assert b.text == "range 5\\~~10"


def test_bold_markers_stripped_from_headings():
    # Headings print bold already; fpdf2's ** would toggle bold off.
    assert md_to_blocks("## **Key** terms") == [Block("heading", "Key terms", 2)]
