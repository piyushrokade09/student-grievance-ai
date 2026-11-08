from sentence_transformers import SentenceTransformer


MODEL_NAME = "sentence-transformers/all-MiniLM-L6-v2"

_model = None


def get_embedding_model() -> SentenceTransformer:
    """Load the embedding model once and reuse it."""
    global _model

    if _model is None:
        print(f"Loading embedding model: {MODEL_NAME}")
        _model = SentenceTransformer(MODEL_NAME)
        print("Embedding model loaded successfully.")

    return _model


def generate_embeddings(texts: list[str]) -> list[list[float]]:
    """Convert a list of text chunks into numerical vectors."""
    if not texts:
        return []

    model = get_embedding_model()

    embeddings = model.encode(
        texts,
        batch_size=16,
        show_progress_bar=True,
        convert_to_numpy=True,
        normalize_embeddings=True,
    )

    return embeddings.tolist()


def generate_query_embedding(query: str) -> list[float]:
    """Generate an embedding for a student's question."""
    if not query or not query.strip():
        raise ValueError("The query cannot be empty.")

    model = get_embedding_model()

    embedding = model.encode(
        query.strip(),
        convert_to_numpy=True,
        normalize_embeddings=True,
    )

    return embedding.tolist()


if __name__ == "__main__":
    sample_texts = [
        "Students must follow the university examination regulations.",
        "Scholarship applications must meet the applicable eligibility criteria.",
        "The hostel has rules for student accommodation.",
    ]

    vectors = generate_embeddings(sample_texts)

    print("\nEmbedding test completed.")
    print(f"Number of input texts: {len(sample_texts)}")
    print(f"Embedding dimensions: {len(vectors[0])}")
    print(f"First vector values: {vectors[0][:5]}")
