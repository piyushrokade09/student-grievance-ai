from pathlib import Path

import chromadb

from rag.embeddings import generate_embeddings
from rag.pdf_loader import load_pdf
from rag.text_splitter import split_pages


# Paths and configuration
RAG_DIR = Path(__file__).resolve().parent
DOCUMENTS_DIR = RAG_DIR / "documents"
CHROMA_DIR = RAG_DIR / "chroma_db"
COLLECTION_NAME = "jspm_university_regulations"

# Persistent ChromaDB client
client = chromadb.PersistentClient(path=str(CHROMA_DIR))

# Use cosine distance for similarity search
collection = client.get_or_create_collection(
    name=COLLECTION_NAME,
    metadata={"hnsw:space": "cosine"},
)


def index_policy_documents(reset: bool = False) -> int:
    """
    Load policy PDFs, split their text into chunks, generate embeddings,
    and store them in ChromaDB.

    Returns the number of indexed chunks.
    """
    global collection

    if reset:
        try:
            client.delete_collection(COLLECTION_NAME)
        except Exception:
            pass

        collection = client.get_or_create_collection(
            name=COLLECTION_NAME,
            metadata={"hnsw:space": "cosine"},
        )

    pdf_files = sorted(DOCUMENTS_DIR.glob("*.pdf"))

    if not pdf_files:
        raise FileNotFoundError(
            f"No PDF documents found in {DOCUMENTS_DIR}"
        )

    total_indexed = 0

    for pdf_path in pdf_files:
        print(f"\nProcessing: {pdf_path.name}")

        pages = load_pdf(str(pdf_path))
        chunks = split_pages(pages, chunk_size=1000, chunk_overlap=200)

        if not chunks:
            print("No text chunks found. Skipping.")
            continue

        documents = [chunk["text"] for chunk in chunks]
        embeddings = generate_embeddings(documents)

        ids = [
            (
                f"{pdf_path.stem}_"
                f"page_{chunk['metadata']['page']}_"
                f"{chunk['id']}"
            )
            for chunk in chunks
        ]

        metadatas = [
            {
                **chunk["metadata"],
                "source": pdf_path.name,
            }
            for chunk in chunks
        ]

        # Upsert prevents duplicate records when indexing again.
        collection.upsert(
            ids=ids,
            documents=documents,
            embeddings=embeddings,
            metadatas=metadatas,
        )

        total_indexed += len(chunks)

        print(f"Chunks processed: {len(chunks)}")
        print(f"Stored in ChromaDB: {pdf_path.name}")

    print("\nIndexing completed.")
    print(f"Chunks processed this run: {total_indexed}")
    print(f"Total chunks in ChromaDB: {collection.count()}")

    return total_indexed


if __name__ == "__main__":
    index_policy_documents()