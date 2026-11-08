
import re

from rag.retriever import retrieve_policy
from rag.llm import generate_answer


POLICY_FILES = {
    "UG": "UGAcademicRulesandRegulations.pdf",
    "PG": "PGAcademicRulesandRegulations.pdf",
    "PHD": "PhDRulesandRegulations.pdf",
}


def resolve_grievance(
    title: str,
    description: str,
    category: str = "",
    priority: str = "",
    department: str = "",
    academic_level: str = "",
) -> dict:
    """Generate a policy-grounded grievance recommendation."""

    if not title or not title.strip():
        raise ValueError("Grievance title cannot be empty.")

    if not description or not description.strip():
        raise ValueError("Grievance description cannot be empty.")

    level = academic_level.strip().upper()

    if level and level not in POLICY_FILES:
        raise ValueError("Academic level must be UG, PG, or PHD.")

    level_context = {
        "UG": "Use undergraduate policy passages only.",
        "PG": "Use postgraduate policy passages only.",
        "PHD": "Use PhD policy passages only.",
        "": (
            "The student's academic level is unknown. "
            "Do not assume UG, PG, or PhD rules are interchangeable. "
            "Clearly distinguish policies where possible."
        ),
    }[level]

    question = (
        f"Grievance title: {title.strip()}\n"
        f"Description: {description.strip()}\n"
        f"Category: {category or 'Not specified'}\n"
        f"Priority: {priority or 'Not specified'}\n"
        f"Department: {department or 'Not assigned'}\n"
        f"Academic level: {level or 'Unknown'}\n\n"
        f"{level_context}\n"
        "Recommend a next step using only explicitly supported policy "
        "statements. Do not invent deadlines, outcomes, contacts, or "
        "escalation routes. Do not claim the grievance is resolved. "
        "If evidence is insufficient, state that clearly."
    )

    # Retrieve policy passages.
    passages = retrieve_policy(question, top_k=10)

    # Restrict passages to the selected academic policy.
    source_prefix = POLICY_FILES.get(level)

    if source_prefix:
        passages = [
            passage
            for passage in passages
            if passage.get("source") == source_prefix
        ][:5]

    # Generate the recommendation.
    answer = generate_answer(question, passages)

    # Extract citations from the generated answer.
    cited_sources = {
        (filename.strip(), int(page))
        for filename, page in re.findall(
            r"\[([^,\]]+\.pdf),\s*p\.?\s*(\d+)\]",
            answer,
            flags=re.IGNORECASE,
        )
    }

    # Return only sources explicitly cited in the answer.
    sources = []
    seen = set()

    for passage in passages:
        source = passage.get("source", "Unknown source")
        page = passage.get("page", "Unknown")

        try:
            page_number = int(page)
        except (TypeError, ValueError):
            continue

        key = (source, page_number)

        if key in cited_sources and key not in seen:
            seen.add(key)
            sources.append({
                "source": source,
                "page": page_number,
            })

    return {
        "recommendation": answer,
        "category": category or "Not specified",
        "priority": priority or "Not specified",
        "department": department or "Not assigned",
        "academic_level": level or "Unknown",
        "sources": sources,
        "retrieved_passages": len(passages),
        "status": "Recommendation generated",
    }
