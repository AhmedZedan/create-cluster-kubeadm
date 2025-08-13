#!/bin/bash

# Function to check if email is valid FQDN (not localhost)
is_valid_email() {
    local email=$1
    
    # Check if email is empty
    if [[ -z "$email" ]]; then
        return 1
    fi
    
    # Check if email contains localhost
    if [[ "$email" == *"@localhost"* ]]; then
        return 1
    fi
    
    # Simple pattern matching for email with domain containing at least one dot
    if [[ "$email" =~ ^[a-zA-Z0-9_.+-]+@([a-zA-Z0-9-]+\.)+[a-zA-Z0-9-]+$ ]]; then
        return 0
    else
        return 1
    fi
}

# Check if file is provided
if [[ $# -ne 1 ]]; then
    echo "Usage: $0 users_file.txt"
    exit 1
fi

file=$1

# Check if file exists
if [[ ! -f "$file" ]]; then
    echo "Error: File $file not found."
    exit 1
fi

# Skip the header line and process each line
line_number=1
while IFS= read -r line; do
    # Skip header
    if [[ $line_number -eq 1 ]]; then
        ((line_number++))
        continue
    fi
    
    # Split the line by comma
    IFS=',' read -ra parts <<< "$line"
    
    # Get name, email and ID, trimming whitespace
    name=$(echo "${parts[0]}" | xargs)
    email=$(echo "${parts[1]}" | xargs)
    user_id=$(echo "${parts[2]}" | xargs)
    
    # Check if email is valid
    if ! is_valid_email "$email"; then
        echo "Warning: Invalid or missing email for user $name"
        ((line_number++))
        continue
    fi
    
    # Check if ID is a valid number
    if ! [[ "$user_id" =~ ^[0-9]+$ ]]; then
        echo "Warning: Invalid or missing ID for user $name"
        ((line_number++))
        continue
    fi
    
    # Determine if ID is odd or even
    if (( user_id % 2 == 0 )); then
        id_type="even"
    else
        id_type="odd"
    fi
    
    # Output the result
    echo "The $user_id of $email is $id_type number."
    
    ((line_number++))
done < "$file"


# id is the last column, may be empty
echo "id is the last column"


#!/bin/bash

set -euo pipefail

# Usage: ./check_users.sh users.txt
if [[ $# -ne 1 ]]; then
    echo "Usage: $0 users_file.txt"
    exit 1
fi

file=$1
if [[ ! -f "$file" ]]; then
    echo "Error: File $file not found." >&2
    exit 1
fi

# Force C locale for portable regex behavior
LC_ALL=C awk '
BEGIN {
  FS = ","                     # simple comma split; we trim fields ourselves
  header_skipped = 0
}

function trim(s) { gsub(/^[ \t\r\n]+|[ \t\r\n]+$/, "", s); return s }

# Portable email checker: local-part allowed chars, dotted domain, TLD length >= 2, not localhost
function is_email(s, n, parts, local, domain, i, labels, cnt) {
  s = trim(s)
  if (s == "") return 0

  n = split(s, parts, "@")
  if (n != 2) return 0

  local = parts[1]
  domain = parts[2]

  if (domain == "localhost") return 0
  # local part: only these chars
  if (local ~ /[^A-Za-z0-9._%+\-]/) return 0

  # domain must have at least one dot and valid labels
  cnt = split(domain, labels, "\\.")
  if (cnt < 2) return 0
  for (i = 1; i <= cnt; i++) {
    if (labels[i] == "" || labels[i] ~ /[^A-Za-z0-9\-]/) return 0
  }
  if (length(labels[cnt]) < 2) return 0  # TLD length >= 2

  return 1
}

{
  # Skip lines that are effectively empty (only whitespace/commas)
  tmp = $0; gsub(/[ \t\r\n,]/, "", tmp); if (tmp == "") next

  # Skip the first non-empty line (header)
  if (!header_skipped) { header_skipped = 1; next }

  name  = trim($1)
  email = (NF >= 2 ? trim($2) : "")
  id    = (NF >= 1 ? trim($NF) : "")

  # Check email first
  if (!is_email(email)) {
    print "Warning: Invalid or missing email for user " name
    next
  }

  # Then check ID (digits only)
  if (id == "" || id !~ /^[0-9]+$/) {
    print "Warning: Invalid or missing ID for user " name
    next
  }

  # Output on success
  uid = id + 0
  parity = (uid % 2 == 0) ? "even" : "odd"
  print "The " uid " of " email " is " parity " number."
}
' "$file"