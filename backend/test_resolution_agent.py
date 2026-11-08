
from agents.resolution_agent import resolve_grievance


if __name__ == "__main__":
    result = resolve_grievance(
        title="Lower examination grade",
        description=(
            "I believe my examination grade is lower than expected. "
            "I want to know the procedure for appealing the grade."
        ),
        category="Examination",
        priority="Medium",
        department="Academics",
        academic_level="UG",
    )

    print("\n=== RESOLUTION AGENT RESULT ===")
    print("\nRecommendation:\n")
    print(result["recommendation"])

    print("\nSources:")
    for source in result["sources"]:
        print(f"- {source['source']}, page {source['page']}")

    print("\nAcademic level:", result["academic_level"])
    print("Status:", result["status"])
    print("Retrieved passages:", result["retrieved_passages"])
