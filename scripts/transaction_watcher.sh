#!/bin/bash

# Lightweight transaction file watcher
# Monitors Downloads directory for ExportedTransactions.ofx and triggers move/rename

# Configuration
DOWNLOADS_DIR="$HOME/Downloads"
MOVE_SCRIPT="/home/aaron/.local/bin/move_rename_downloaded_transactions.sh"

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

# Function to print colored output (systemd will handle logging)
print_status() {
    echo -e "${GREEN}[WATCHER]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WATCHER]${NC} $1"
}

print_error() {
    echo -e "${RED}[WATCHER]${NC} $1"
}

# Check if inotifywait is available
if ! command -v inotifywait &> /dev/null; then
    print_error "inotifywait not found. Please install inotify-tools:"
    print_error "  sudo pacman -S inotify-tools"
    exit 1
fi

# Check if move script exists
if [ ! -f "$MOVE_SCRIPT" ]; then
    print_error "Move script not found: $MOVE_SCRIPT"
    exit 1
fi

print_status "Starting transaction file watcher..."
print_status "Monitoring: $DOWNLOADS_DIR"
print_status "Logs: systemd journal (use 'journalctl --user -u transaction-watcher.service')"
print_status "Press Ctrl+C to stop"

# Function to handle cleanup on exit
cleanup() {
    print_status "Stopping watcher..."
    exit 0
}

# Set up signal handlers
trap cleanup SIGINT SIGTERM

# Main watching loop
inotifywait -m -e close_write,moved_to --format '%w%f %e' "$DOWNLOADS_DIR" | while read file event; do
    # Check if the file is our target file
    if [[ "$(basename "$file")" == "ExportedTransactions.ofx" ]]; then
        print_status "Detected $event: $file"
        
        # Small delay to ensure file is fully written
        sleep 1
        
        # Check if file still exists and is readable
        if [ -f "$file" ] && [ -r "$file" ]; then
            print_status "Processing file: $file"
            
            # Run the move script
            if "$MOVE_SCRIPT"; then
                print_status "Successfully processed transaction file"
            else
                print_error "Failed to process transaction file"
            fi
        else
            print_warning "File disappeared or became unreadable: $file"
        fi
    fi
done
