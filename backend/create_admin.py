
import getpass
import re

from pwdlib import PasswordHash
from database.mongodb import users_collection

password_hash = PasswordHash.recommended()

print("\n=== Student Grievance AI: Admin Setup ===\n")

email = input("Admin email: ").strip().lower()
full_name = input("Admin full name: ").strip()

if not re.fullmatch(r"[^@\s]+@[^@\s]+\.[^@\s]+", email):
    raise SystemExit("Invalid email address.")

if not full_name:
    raise SystemExit("Full name is required.")

password = getpass.getpass("Admin password (minimum 12 characters): ")

if len(password) < 12:
    raise SystemExit("Password must contain at least 12 characters.")

confirm = getpass.getpass("Confirm password: ")

if password != confirm:
    raise SystemExit("Passwords do not match.")

existing = users_collection.find_one({"email": email})

if existing:
    answer = input(
        "This email already exists. Promote this account to admin? (yes/no): "
    ).strip().lower()

    if answer != "yes":
        raise SystemExit("Admin setup cancelled.")

    users_collection.update_one(
        {"email": email},
        {
            "$set": {
                "role": "admin",
                "full_name": full_name,
            }
        },
    )

    print("\nExisting account successfully promoted to admin.")

else:
    admin_id = "ADM-" + __import__("uuid").uuid4().hex[:8].upper()

    users_collection.insert_one({
        "user_id": admin_id,
        "full_name": full_name,
        "email": email,
        "student_id": admin_id,
        "password_hash": password_hash.hash(password),
        "role": "admin",
    })

    print("\nAdmin account created successfully!")

print("Admin email:", email)
print("Role: admin")
