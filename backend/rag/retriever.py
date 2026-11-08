
import re

from rag.embeddings import generate_query_embedding
from rag.vector_store import collection


APPEAL_TERMS = (
    "appeal",
    "revaluation",
    "re-evaluation",
    "rechecking",
    "lower grade",
    "incorrect marks",
    "challenge marks",
    "review of marks",
    "answer script",
)


APPEAL_KEYWORDS = [
    ("appeal to the dean academics", 5),
    ("lower grade", 5),
    ("revision of marks", 4),
    ("before the commencement of the next semester", 4),
    ("prescribed fees", 3),
    ("previous evaluation", 3),
    ("semester grade report", 2),
    ("answer script", 1),
    ("committee", 1),
]


STOPWORDS = {
    "a", "an", "and", "are", "can", "do", "for", "how",
    "i", "if", "in", "is", "it", "me", "my", "of", "on",
    "or", "the", "to", "what", "when", "where", "which",
    "who", "why", "with", "would", "you", "your",
}


def _is_appeal_query(query: str) -> bool:
    text = query.lower()

    return any(term in text for term in APPEAL_TERMS) or (
        "review" in text and "marks" in text
    )


def _get_policy_source_filter(query: str) -> dict | None:
    """Identify the academic level explicitly mentioned in a question."""

    text = query.lower()

    if re.search(r"\b(phd|ph\.d|doctoral|doctorate)\b", text):
        return {"source": "PhDRulesandRegulations.pdf"}

    if re.search(
        r"\b(postgraduate|post-graduate|post graduate|masters|mba|mca|mtech|msc|mcom)\b",
        text,
    ):
        return {"source": "PGAcademicRulesandRegulations.pdf"}

    if re.search(
        r"\b(undergraduate|under-graduate|under graduate|bachelor|bca|bba|bcom|bsc|btech)\b",
        text,
    ):
        return {"source": "UGAcademicRulesandRegulations.pdf"}

    return None


def retrieve_policy(query: str, top_k: int = 5) -> list[dict]:
    """Retrieve and rank policy passages using semantic and keyword relevance."""

    if not query or not query.strip():
        raise ValueError("Query cannot be empty.")

    if top_k < 1:
        raise ValueError("top_k must be at least 1.")

    count = collection.count()

    if count == 0:
        return []

    normalized_query = query.strip()

    # Identify the academic level before expanding the query.
    source_filter = _get_policy_source_filter(normalized_query)

    # Expand student terminology only for grade-appeal questions.
    if _is_appeal_query(normalized_query):
        normalized_query += (
            " appeal to Dean Academics about instructor awarding "
            "a lower grade than expected. Application before "
            "commencement of next semester, prescribed fees. "
            "Committee reviews previous evaluation and answer script. "
            "Revision of marks and Semester Grade Report."
        )

    query_embedding = generate_query_embedding(normalized_query)

    candidate_count = min(max(top_k * 4, 10), count)

    query_arguments = {
        "query_embeddings": [query_embedding],
        "n_results": candidate_count,
        "include": ["documents", "metadatas", "distances"],
    }

    # Restrict retrieval to the relevant academic policy when identified.
    if source_filter:
        query_arguments["where"] = source_filter

    results = collection.query(**query_arguments)

    documents = results["documents"][0] or []
    metadatas = results["metadatas"][0] or []
    distances = results["distances"][0] or []

    if _is_appeal_query(query):
        weighted_keywords = APPEAL_KEYWORDS
    else:
        query_words = {
            word.lower().strip(".,?!:;()[]{}\"'")
            for word in normalized_query.split()
        }

        weighted_keywords = [
            (word, 1)
            for word in query_words
            if len(word) > 2 and word not in STOPWORDS
        ]

    candidates = []
    seen = set()

    for document, metadata, distance in zip(
        documents, metadatas, distances
    ):
        source = metadata.get("source", "Unknown")
        page = metadata.get("page", "Unknown")
        key = (source, page, document)

        if key in seen:
            continue

        seen.add(key)
        text_lower = document.lower()

        matched_keywords = [
            (keyword, weight)
            for keyword, weight in weighted_keywords
            if keyword in text_lower
        ]

        keyword_score = sum(
            weight for _, weight in matched_keywords
        )

        relevance_score = float(distance) - min(
            keyword_score * 0.025, 0.20
        )

        candidates.append({
            "text": document,
            "source": source,
            "page": page,
            "distance": float(distance),
            "keyword_score": keyword_score,
            "relevance_score": relevance_score,
        })

    candidates.sort(
        key=lambda item: (
            item["relevance_score"],
            item["distance"],
        )
    )

    return candidates[:top_k]


if __name__ == "__main__":
    test_queries = [
        "What are the rules for undergraduate students?",
        "What are the rules for postgraduate students?",
        "What are the rules for PhD students?",
        "What are the rules for revaluation of examination marks?",
    ]

    for query in test_queries:
        print(f"\n{'=' * 75}")
        print(f"QUESTION: {query}")

        results = retrieve_policy(query, top_k=3)

        for index, result in enumerate(results, start=1):
            print(f"\nResult {index}")
            print(
                f"Source: {result['source']}, "
                f"page {result['page']}"
            )
            print(f"Distance: {result['distance']:.4f}")
            print(f"Keyword score: {result['keyword_score']}")
            print(f"Relevance score: {result['relevance_score']:.4f}")
            print(f"Text: {result['text'][:900]}")
