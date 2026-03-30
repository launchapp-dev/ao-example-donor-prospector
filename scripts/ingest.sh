#!/usr/bin/env bash
# ingest.sh — Validate and normalize data/prospects.csv into data/validated-prospects.json
# Exits non-zero if required fields are missing or file is malformed.

set -euo pipefail

INPUT="data/prospects.csv"
OUTPUT="data/validated-prospects.json"
REQUIRED_FIELDS=("name" "source" "initial_wealth_indicator")

if [[ ! -f "$INPUT" ]]; then
  echo "ERROR: $INPUT not found. Cannot proceed." >&2
  exit 1
fi

echo "Ingesting prospects from $INPUT..."

# Read header row
HEADER=$(head -1 "$INPUT")
IFS=',' read -ra COLUMNS <<< "$HEADER"

# Validate required fields exist in header
for field in "${REQUIRED_FIELDS[@]}"; do
  found=false
  for col in "${COLUMNS[@]}"; do
    if [[ "$(echo "$col" | tr -d '[:space:]')" == "$field" ]]; then
      found=true
      break
    fi
  done
  if [[ "$found" == "false" ]]; then
    echo "ERROR: Required field '$field' not found in CSV header." >&2
    echo "Header: $HEADER" >&2
    exit 1
  fi
done

echo "Header validation passed. Required fields present: ${REQUIRED_FIELDS[*]}"

# Count data rows (exclude header)
ROW_COUNT=$(tail -n +2 "$INPUT" | grep -c '[^[:space:]]' || true)
echo "Found $ROW_COUNT prospect rows."

if [[ "$ROW_COUNT" -eq 0 ]]; then
  echo "ERROR: No prospect rows found in $INPUT." >&2
  exit 1
fi

# Build JSON using Python (available on macOS/Linux)
python3 - <<'PYEOF'
import csv
import json
import sys
import re
from datetime import datetime

input_file = "data/prospects.csv"
output_file = "data/validated-prospects.json"

REQUIRED = ["name", "source", "initial_wealth_indicator"]
VALID_WEALTH = {"low", "medium", "high"}

prospects = []
errors = []

with open(input_file, newline="", encoding="utf-8") as f:
    reader = csv.DictReader(f)
    for i, row in enumerate(reader, start=2):  # row 1 is header
        # Strip whitespace from all fields
        row = {k.strip(): v.strip() for k, v in row.items()}

        row_errors = []

        # Check required fields
        for field in REQUIRED:
            if not row.get(field):
                row_errors.append(f"Missing required field: {field}")

        # Validate wealth indicator value
        wi = row.get("initial_wealth_indicator", "").lower()
        if wi and wi not in VALID_WEALTH:
            row_errors.append(f"Invalid initial_wealth_indicator: '{wi}' (must be low/medium/high)")

        # Generate name_slug
        name = row.get("name", "")
        name_slug = re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")

        if row_errors:
            errors.append({"row": i, "name": name, "errors": row_errors})
        else:
            prospects.append({
                "name": name,
                "name_slug": name_slug,
                "source": row.get("source", ""),
                "initial_wealth_indicator": wi,
                "relationship_warmth": row.get("relationship_warmth", "cold"),
                "notes": row.get("notes", ""),
                "email": row.get("email", ""),
                "city": row.get("city", ""),
                "state": row.get("state", ""),
                "ingested_at": datetime.utcnow().isoformat() + "Z"
            })

if errors:
    print("VALIDATION ERRORS:", file=sys.stderr)
    for e in errors:
        print(f"  Row {e['row']} ({e['name']}): {'; '.join(e['errors'])}", file=sys.stderr)
    sys.exit(1)

output = {
    "ingested_at": datetime.utcnow().isoformat() + "Z",
    "total_count": len(prospects),
    "prospects": prospects
}

with open(output_file, "w", encoding="utf-8") as f:
    json.dump(output, f, indent=2)

print(f"Successfully validated and wrote {len(prospects)} prospects to {output_file}")
PYEOF

echo "Ingest complete: $OUTPUT written."
