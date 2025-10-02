#!/bin/bash

# Script to move and rename downloaded bank transactions
# Moves ExportedTransactions.ofx from Downloads to Finances/transactions with month-based naming

# Configuration
DOWNLOADS_DIR="$HOME/Downloads"
TARGET_DIR="/home/aaron/Documents/Finances/transactions"
SOURCE_FILENAME="ExportedTransactions.ofx"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if source file exists
if [ ! -f "$DOWNLOADS_DIR/$SOURCE_FILENAME" ]; then
    print_error "Source file '$SOURCE_FILENAME' not found in $DOWNLOADS_DIR"
    exit 1
fi

# Create target directory if it doesn't exist
if [ ! -d "$TARGET_DIR" ]; then
    print_status "Creating target directory: $TARGET_DIR"
    mkdir -p "$TARGET_DIR"
    if [ $? -ne 0 ]; then
        print_error "Failed to create target directory: $TARGET_DIR"
        exit 1
    fi
fi

# Get current date and calculate previous month
CURRENT_DATE=$(date +%Y-%m-%d)
CURRENT_YEAR=$(date +%Y)
CURRENT_MONTH=$(date +%m)

# Calculate previous month
if [ "$CURRENT_MONTH" = "01" ]; then
    PREV_MONTH="12"
    PREV_YEAR=$((CURRENT_YEAR - 1))
else
    PREV_MONTH=$(printf "%02d" $((10#$CURRENT_MONTH - 1)))
    PREV_YEAR=$CURRENT_YEAR
fi

# Create new filename
NEW_FILENAME="${PREV_MONTH}-${PREV_YEAR}-transactions.ofx"
TARGET_PATH="$TARGET_DIR/$NEW_FILENAME"

# Check if target file already exists
if [ -f "$TARGET_PATH" ]; then
    print_warning "Target file already exists: $TARGET_PATH"
    read -p "Do you want to overwrite it? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_status "Operation cancelled"
        exit 0
    fi
fi

# Move and rename the file
print_status "Moving '$SOURCE_FILENAME' to '$TARGET_PATH'"
mv "$DOWNLOADS_DIR/$SOURCE_FILENAME" "$TARGET_PATH"

if [ $? -eq 0 ]; then
    print_status "Successfully moved and renamed file to: $TARGET_PATH"
    
    # Show file details
    FILE_SIZE=$(du -h "$TARGET_PATH" | cut -f1)
    print_status "File size: $FILE_SIZE"
    print_status "File created: $(date -r "$TARGET_PATH" '+%Y-%m-%d %H:%M:%S')"
else
    print_error "Failed to move file"
    exit 1
fi
