from pathlib import Path
import pymupdf


def load_pdf(pdf_path: str) -> list[dict]:
    """
    Extract text from a PDF, preserving page-level information.

    Returns:
        A list of dictionaries containing page text and metadata.
    """
    path = Path(pdf_path).expanduser().resolve()

    if not path.exists():
        raise FileNotFoundError(f"PDF file not found: {path}")

    if path.suffix.lower() != ".pdf":
        raise ValueError(f"Expected a PDF file, received: {path.name}")

    pages = []

    with pymupdf.open(path) as document:
        if document.is_encrypted:
            raise ValueError(f"The PDF is encrypted: {path.name}")

        for page_number, page in enumerate(document, start=1):
            text = page.get_text("text").strip()

            if text:
                pages.append(
                    {
                        "text": text,
                        "metadata": {
                            "source": path.name,
                            "page": page_number,
                            "file_path": str(path),
                        },
                    }
                )

    if not pages:
        raise ValueError(
            f"No extractable text found in {path.name}. "
            "The PDF may be scanned and require OCR."
        )

    return pages


if __name__ == "__main__":
    pdf_directory = Path(__file__).parent / "documents"
    pdf_files = list(pdf_directory.glob("*.pdf"))

    if not pdf_files:
        print("No PDF files found in rag/documents/.")
        print("Add a college-policy PDF and run this script again.")
    else:
        for pdf_file in pdf_files:
            extracted_pages = load_pdf(str(pdf_file))
            total_characters = sum(
                len(page["text"]) for page in extracted_pages
            )

            print(f"\nPDF: {pdf_file.name}")
            print(f"Pages with extractable text: {len(extracted_pages)}")
            print(f"Total extracted characters: {total_characters}")
            print("\nFirst 500 characters:")
            print(extracted_pages[0]["text"][:500])
