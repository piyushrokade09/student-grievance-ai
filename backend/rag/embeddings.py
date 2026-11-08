import os
import math
import requests
from dotenv import load_dotenv

load_dotenv()

MODEL_NAME = "@cf/baai/bge-small-en-v1.5"
EMBEDDING_DIMENSIONS = 384
BATCH_SIZE = 16

ACCOUNT_ID = os.getenv("CLOUDFLARE_ACCOUNT_ID")
API_TOKEN = os.getenv("CLOUDFLARE_API_TOKEN")

API_URL = (
    f"https://api.cloudflare.com/client/v4/accounts/"
    f"{ACCOUNT_ID}/ai/run/{MODEL_NAME}"
    if ACCOUNT_ID
    else None
)


def generate_embeddings(texts: list[str]) -> list[list[float]]:
    """Generate normalized embeddings using Cloudflare Workers AI."""

    if not texts:
        return []

    if not ACCOUNT_ID or not API_TOKEN:
        raise RuntimeError("Cloudflare credentials are missing from .env")

    all_embeddings = []

    for start in range(0, len(texts), BATCH_SIZE):
        batch = texts[start:start + BATCH_SIZE]

        response = requests.post(
            API_URL,
            headers={
                "Authorization": f"Bearer {API_TOKEN}",
                "Content-Type": "application/json",
            },
            json={"text": batch},
            timeout=90,
        )

        response.raise_for_status()

        data = response.json()

        if not data.get("success"):
            raise RuntimeError(
                f"Cloudflare embedding error: {data.get('errors')}"
            )

        vectors = data["result"]["data"]

        if len(vectors) != len(batch):
            raise RuntimeError("Cloudflare returned an unexpected number of embeddings.")

        for vector in vectors:
            if len(vector) != EMBEDDING_DIMENSIONS:
                raise RuntimeError("Unexpected embedding dimensions.")

            # Normalize vectors to match the previous implementation.
            norm = math.sqrt(sum(value * value for value in vector))

            if norm == 0:
                raise RuntimeError("Cloudflare returned a zero-length embedding.")

            normalized = [value / norm for value in vector]
            all_embeddings.append(normalized)

    return all_embeddings


def generate_query_embedding(query: str) -> list[float]:
    """Generate an embedding for a student's question."""

    if not query or not query.strip():
        raise ValueError("The query cannot be empty.")

    embeddings = generate_embeddings([query.strip()])

    return embeddings[0]


if __name__ == "__main__":
    sample_texts = [
        "Students must follow the university examination regulations.",
        "Scholarship applications must meet the applicable eligibility criteria.",
        "The hostel has rules for student accommodation.",
    ]

    vectors = generate_embeddings(sample_texts)

    print("\nCloudflare embedding test completed.")
    print(f"Number of input texts: {len(sample_texts)}")
    print(f"Embedding dimensions: {len(vectors[0])}")
    print(f"First vector values: {vectors[0][:5]}")
