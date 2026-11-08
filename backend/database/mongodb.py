
import os
from pymongo import MongoClient
from dotenv import load_dotenv

# Load environment variables from backend/.env
load_dotenv()

# Use cloud MongoDB URL when configured.
# Otherwise, use local MongoDB.
MONGO_URL = os.getenv(
    "MONGO_URL",
    "mongodb://127.0.0.1:27017"
)

client = MongoClient(
    MONGO_URL,
    serverSelectionTimeoutMS=5000
)

# Database
db = client["student_grievance"]

# Collections
grievances_collection = db["grievances"]
users_collection = db["users"]


def test_connection():
    try:
        client.admin.command("ping")
        print("MongoDB connected successfully!")
        return True

    except Exception as e:
        print("MongoDB connection failed:", e)
        return False
