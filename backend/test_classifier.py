from agents.classifier import classify_grievance


result = classify_grievance(
    title="Scholarship payment not received",
    description=(
        "I have not received my scholarship payment "
        "for the current academic year. Please check "
        "my scholarship status and provide an update."
    )
)

print("\nAI CLASSIFICATION")
print("-----------------")
print("Category:", result["category"])
print("Priority:", result["priority"])
print("Department:", result["department"])
print("Reason:", result["reason"])