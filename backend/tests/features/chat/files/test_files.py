import io
import os
import pytest
from werkzeug.datastructures import FileStorage
from app.features.chat.services import FilesService, FileValidationError

def test_png_allowed():
    png_data = b'\x89PNG\r\n\x1a\n' + b'\x00' * 100
    file = FileStorage(stream=io.BytesIO(png_data), filename='test.png')
    path = FilesService.validate_and_save_file(file)
    assert path is not None
    FilesService.cleanup_file(path)

def test_pdf_allowed():
    pdf_data = b'%PDF-1.4' + b'\x00' * 100
    file = FileStorage(stream=io.BytesIO(pdf_data), filename='test.pdf')
    path = FilesService.validate_and_save_file(file)
    assert path is not None
    FilesService.cleanup_file(path)

def test_jpg_allowed():
    jpg_data = b'\xff\xd8\xff' + b'\x00' * 100
    file = FileStorage(stream=io.BytesIO(jpg_data), filename='test.jpg')
    path = FilesService.validate_and_save_file(file)
    assert path is not None
    FilesService.cleanup_file(path)

def test_heic_allowed():
    heic_data = b'\x00\x00\x00 ftypheic' + b'\x00' * 100
    file = FileStorage(stream=io.BytesIO(heic_data), filename='test.heic')
    path = FilesService.validate_and_save_file(file)
    assert path is not None
    FilesService.cleanup_file(path)

def test_invalid_file_rejected():
    txt_data = b'this is text'
    file = FileStorage(stream=io.BytesIO(txt_data), filename='test.txt')
    with pytest.raises(FileValidationError):
        FilesService.validate_and_save_file(file)

def test_file_size_exceeded():
    large_data = b'%PDF-1.4' + b'\x00' * (26 * 1024 * 1024)
    file = FileStorage(stream=io.BytesIO(large_data), filename='large.pdf')
    with pytest.raises(FileValidationError, match="size exceeds") as exc:
        FilesService.validate_and_save_file(file)
    assert "20 MB" in str(exc.value)


def test_validate_total_size_under_20mb_ok():
    files = [
        FileStorage(stream=io.BytesIO(b'%PDF-1.4'), filename='a.pdf'),
        FileStorage(stream=io.BytesIO(b'%PDF-1.4'), filename='b.pdf'),
    ]
    FilesService.validate_total_size(files)  # does not raise


def test_validate_total_size_over_20mb_413():
    large = b'%PDF-1.4' + b'\x00' * (11 * 1024 * 1024)
    files = [
        FileStorage(stream=io.BytesIO(large), filename='a.pdf'),
        FileStorage(stream=io.BytesIO(large), filename='b.pdf'),
    ]
    with pytest.raises(FileValidationError) as exc:
        FilesService.validate_total_size(files)
    assert exc.value.code == "file_too_large"
    assert exc.value.status == 413

def test_cleanup_removes_file():
    pdf_data = b'%PDF-1.4' + b'\x00' * 100
    file = FileStorage(stream=io.BytesIO(pdf_data), filename='test.pdf')
    path = FilesService.validate_and_save_file(file)
    assert os.path.exists(path)
    FilesService.cleanup_file(path)
    assert not os.path.exists(path)

def test_saved_name_ignores_client_filename():
    pdf_data = b'%PDF-1.4\n...'
    file = FileStorage(stream=io.BytesIO(pdf_data), filename='a,b ' + 'عقد' * 200 + '.pdf')
    path = FilesService.validate_and_save_file(file)
    try:
        assert ',' not in path
        assert 'عقد' not in path
        assert len(os.path.basename(path)) == 32  # uuid4 hex
    finally:
        FilesService.cleanup_file(path)
