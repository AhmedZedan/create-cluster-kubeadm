#!/usr/bin/env python3

import re 
import sys

def is_valid_email(email):
    """Check if email is a valid FQDN email address (not localhost)"""
    if not email:
        return False
    
    # Simple regex for email validation with FQDN (requires a domain with at least one dot)
    pattern = r'^[a-zA-Z0-9_.+-]+@([a-zA-Z0-9-]+\.)+[a-zA-Z0-9-]+$'
    
    # Additional check to exclude localhost
    if '@localhost' in email:
        return False
        
    return bool(re.match(pattern, email))

def process_users_file(file_path):
    """Process the users file line by line"""
    try:
        with open(file_path, 'r') as f:
            # Skip the header line
            next(f, None)
            
            for line_number, line in enumerate(f, 2):  # Start from line 2 (after header)
                # Strip and split the line by comma
                parts = [part.strip() for part in line.strip().split(',')]
                
                # Check if we have enough parts
                if len(parts) < 3:
                    print(f"Warning: Line {line_number} has insufficient data: {line.strip()}")
                    # continue
                
                name, email, user_id = parts[0], parts[1], parts[2] if len(parts) >= 3 else ""
                
                # Check if email is valid
                if not is_valid_email(email):
                    print(f"Warning: Invalid or missing email for user {name}")
                    continue
                
                # Check if ID is a valid number
                if not user_id.isdigit():
                    print(f"Warning: Invalid or missing ID for user {name}")
                    continue
                
                # Determine if ID is odd or even
                id_num = int(user_id)
                id_type = "even" if id_num % 2 == 0 else "odd"
                
                # Output the result
                print(f"The {user_id} of {email} is {id_type} number.")
                
    except FileNotFoundError:
        print(f"Error: File {file_path} not found.")
        sys.exit(1)
    except Exception as e:
        print(f"Error processing file: {e}")
        sys.exit(1)

if __name__ == "__main__":
    if len(sys.argv) != 2:
        print(f"Error: Expected exactly 1 argument, but received {len(sys.argv)-1}.")
        print("\nUSAGE:")
        print(f"  python {sys.argv[0]} <users_file>")
        print("\nARGUMENTS:")
        print("  <users_file>    Path to CSV file containing user data with headers")
        print("\nEXAMPLE:")
        print(f"  python {sys.argv[0]} ./data/users.txt")
        print("\nDESCRIPTION:")
        print("  This script validates email addresses in the provided txt file")
        print("  and outputs errors for any invalid entries.")
        sys.exit(1)
    
    process_users_file(sys.argv[1])