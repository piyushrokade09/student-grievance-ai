
from rag.retriever import retrieve_policy
from rag.llm import generate_answer


def ask_policy_question(
    question: str,
    top_k: int = 5,
) -> dict:
    """Retrieve policy passages and generate a cited answer."""

    if not question or not question.strip():
        raise ValueError("Question cannot be empty.")

    # 1. Retrieve relevant passages from ChromaDB.
    passages = retrieve_policy(
        query=question.strip(),
        top_k=top_k,
    )

    # 2. Generate an answer using the retrieved passages.
    answer = generate_answer(
        question=question.strip(),
        passages=passages,
    )

    # 3. Return the answer and its source references.
    sources = []
    seen_sources = set()

    for passage in passages:
        source = passage.get("source", "Unknown source")
        page = passage.get("page", "Unknown")
        key = (source, page)

        if key not in seen_sources:
            seen_sources.add(key)
            sources.append({
                "source": source,
                "page": page,
            })

    return {
        "question": question.strip(),
        "answer": answer,
        "sources": sources,
        "retrieved_passages": len(passages),
    }


if __name__ == "__main__":
    question = input("Enter your student policy question: ").strip()

    if not question:
        print("Please enter a question.")
    else:
        try:
            result = ask_policy_question(question)

            print("\n" + "=" * 70)
            print("QUESTION")
            print(result["question"])

            print("\nANSWER")
            print(result["answer"])

            print("\nSOURCES")
            if result["sources"]:
                for source in result["sources"]:
                    print(
                        f"- {source['source']}, "
                        f"page {source['page']}"
                    )
            else:
                print("No source passages were retrieved.")

            print(
                f"\nRetrieved passages: "
                f"{result['retrieved_passages']}"
            )
            print("=" * 70)

        except Exception as exc:
            print(f"\nRAG pipeline failed: {exc}")
            raise
