import os
import json
from groq import Groq
from dotenv import load_dotenv

load_dotenv()

client = Groq(
    api_key=os.getenv("GROQ_API_KEY")
)


def classify_grievance(title: str, description: str) -> dict:
    prompt = f"""
You are an AI student grievance classification agent.

Analyze the student's grievance and classify it.

Student Grievance:

Title:
{title}

Description:
{description}

Choose exactly one category from:
Academic, Examination, Fees, Scholarship, Attendance, Hostel, Library, Other

Choose exactly one priority from:
Low, Medium, High, Urgent

Choose the most appropriate department from:
Academic Department,
Examination Department,
Accounts Department,
Scholarship / Student Welfare Department,
Attendance / Academic Department,
Hostel Administration,
Library Department,
General Administration

Return ONLY valid JSON in this exact format:

{{
    "category": "Scholarship",
    "priority": "High",
    "department": "Scholarship / Student Welfare Department",
    "reason": "Short explanation"
}}
"""

    response = client.chat.completions.create(
       model="openai/gpt-oss-20b",
        messages=[
            {
                "role": "system",
                "content": "You are a precise grievance classification AI."
            },
            {
                "role": "user",
                "content": prompt
            }
        ],
        temperature=0
    )

    content = response.choices[0].message.content.strip()

    try:
        result = json.loads(content)
    except json.JSONDecodeError:
        raise Exception(
            f"AI returned invalid JSON: {content}"
        )

    return result