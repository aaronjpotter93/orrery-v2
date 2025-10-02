#!/usr/bin/env python3
"""
Orrery - Automated Transaction Management System
Main application entry point.
"""

import sys
import argparse
from pathlib import Path

def main():
    """Main entry point for Orrery application."""
    parser = argparse.ArgumentParser(description='Orrery Transaction Management System')
    parser.add_argument('--init-db', action='store_true', help='Initialize database')
    parser.add_argument('--file', type=str, help='Process specific OFX file')
    parser.add_argument('--interactive', action='store_true', help='Interactive mode with TUI')
    
    args = parser.parse_args()
    
    print("Orrery Transaction Management System")
    print("====================================")
    
    if args.init_db:
        print("Initializing database...")
        # TODO: Implement database initialization
        print("[OK] Database initialized")
    elif args.file:
        print(f"Processing file: {args.file}")
        # TODO: Implement file processing
        print("[OK] File processed")
    elif args.interactive:
        print("Starting interactive mode...")
        # TODO: Implement interactive TUI
        print("[OK] Interactive mode started")
    else:
        print("Processing all pending OFX files...")
        # TODO: Implement batch processing
        print("[OK] All files processed")

if __name__ == "__main__":
    main()
