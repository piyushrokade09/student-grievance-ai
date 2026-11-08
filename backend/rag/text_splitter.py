def split_pages(
    pages: list[dict],
    chunk_size: int = 1000,
    chunk_overlap: int = 200,
) -> list[dict]:
    """
    Split extracted PDF pages into overlapping text chunks.

    Each chunk preserves the source document and page metadata.
    """

    if chunk_size <= 0:
        raise ValueError("chunk_size must be greater than zero.")

    if chunk_overlap < 0 or chunk_overlap >= chunk_size:
        raise ValueError(
            "chunk_overlap must be non-negative and smaller than chunk_size."
        )

    chunks = []
    step = chunk_size - chunk_overlap

    for page in pages:
        text = page["text"].strip()

        if not text:
            continue

        start = 0

        while start < len(text):
            end = min(start + chunk_size, len(text))
            chunk_text = text[start:end].strip()

            if chunk_text:
                chunk_id = f"chunk_{len(chunks) + 1}"

                chunks.append(
                    {
                        "id": chunk_id,
                        "text": chunk_text,
                        "metadata": {
                            **page["metadata"],
                            "chunk_id": chunk_id,
                        },
                    }
                )

            if end == len(text):
                break

            start += step

    return chunks


if __name__ == "__main__":
    from pathlib import Path
    from rag.pdf_loader import load_pdf

    documents_dir = Path(__file__).parent / "documents"
    pdf_files = sorted(documents_dir.glob("*.pdf"))

    if not pdf_files:
        print("No PDFs found in rag/documents/.")
    else:
        all_chunks = []

        for pdf_file in pdf_files:
            pages = load_pdf(str(pdf_file))
            chunks = split_pages(pages)

            all_chunks.extend(chunks)

            print(f"\nDocument: {pdf_file.name}")
            print(f"Pages extracted: {len(pages)}")
            print(f"Chunks generated: {len(chunks)}")
            print("\nFirst chunk preview:")
            print(chunks[0]["text"][:300])

        print("\n==============================")
        print(f"Total chunks generated: {len(all_chunks)}")
        print("==============================")
