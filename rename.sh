
#!/usr/bin/env bash

# ==========================================
# Configuration: Allowed file extensions
# ==========================================

ALLOWED_EXTENSIONS=(
    "flac"
    "wav"
    "dts"
    "dtshd"
    "m4a"
    "ac3"
    "mp3"
)

# ==========================================
# Get selected folder from GNOME Files
# ==========================================

SELECTED="${NAUTILUS_SCRIPT_SELECTED_FILE_PATHS:-}"

# Remove trailing newlines added by Nautilus
while [[ "$SELECTED" == *$'\n' ]]; do
    SELECTED="${SELECTED%$'\n'}"
done

# Fallback: use current Nautilus directory
if [[ -z "$SELECTED" ]]; then
    CURRENT_URI="${NAUTILUS_SCRIPT_CURRENT_URI:-}"

    SELECTED=$(python3 -c '
import sys
from urllib.parse import urlparse, unquote

uri = sys.argv[1]
print(unquote(urlparse(uri).path))
' "$CURRENT_URI")
fi

# Reject multiple selections
if [[ "$SELECTED" == *$'\n'* ]]; then
    zenity --error --text="Please select only one folder."
    exit 1
fi

DIR="$SELECTED"

if [[ ! -d "$DIR" ]]; then
    zenity --error --text="Selected item is not a folder."
    exit 1
fi

RENAMED=0
SKIPPED=0
IGNORED=0

# ==========================================
# Process files
# ==========================================

while IFS= read -r -d '' FILE; do

    BASENAME="${FILE##*/}"

    # Extract extension
    if [[ "$BASENAME" != *.* || "$BASENAME" == .* ]]; then
        ((IGNORED++))
        continue
    fi

    EXT="${BASENAME##*.}"
    EXT_LOWER="${EXT,,}"

    # Check allowed extensions
    ALLOWED=false

    for ALLOWED_EXT in "${ALLOWED_EXTENSIONS[@]}"; do
        if [[ "$EXT_LOWER" == "$ALLOWED_EXT" ]]; then
            ALLOWED=true
            break
        fi
    done

    if [[ "$ALLOWED" == false ]]; then
        ((IGNORED++))
        continue
    fi

    # Separate filename and extension
    NAME="${BASENAME%.*}"

    # Remove leading numbers, spaces and special characters
    NEW_NAME=$(printf '%s' "$NAME" | sed -E 's/^(@tamildts|[[:space:][:punct:][:digit:]]+)+//')

    # Capitalize first letter
    NEW_NAME="${NEW_NAME^}"

    if [[ -z "$NEW_NAME" ]]; then
        ((SKIPPED++))
        continue
    fi

# Get the original directory containing this file
FILE_DIR="${FILE%/*}"

# Build destination inside the same directory
TARGET="$FILE_DIR/$NEW_NAME.$EXT"

# Handle naming conflicts within the same directory
COUNT=1

while [[ -e "$TARGET" || -L "$TARGET" ]]; do
    if [[ "$TARGET" == "$FILE" ]]; then
        break
    fi

    TARGET="$FILE_DIR/$NEW_NAME $COUNT.$EXT"
    ((COUNT++))
done

# Rename without moving across directories
if [[ "$FILE" != "$TARGET" ]]; then
    if mv -- "$FILE" "$TARGET"; then
        ((RENAMED++))
    else
        ((SKIPPED++))
    fi
fi


done < <(find "$DIR" -type f -print0)

# ==========================================
# Completion dialog
# ==========================================

zenity --info \
    --title="Rename Audio Files" \
    --text="Renaming completed!

Files renamed: $RENAMED
Files skipped: $SKIPPED
Files ignored (extension not allowed): $IGNORED"
