# Orrery - Automated Transaction Management System

Orrery is a comprehensive financial transaction management system that automatically processes bank transactions, provides interactive tagging through a TUI, and stores data in a SQLite database for analysis via LibreOffice Calc.

## System Architecture

### Core Components

1. **Background Monitoring Scripts** (`~/.local/bin/`)
   - `transaction_watcher.sh` - Monitors Downloads folder for `ExportedTransactions.ofx`
   - `move_rename_downloaded_transactions.sh` - Moves and renames files to monthly archives

2. **Main Processing Application** (`orrery.py`)
   - Parses OFX files and imports to SQLite database
   - Interactive TUI for transaction tagging and rule learning
   - Automatic cleanup of processed OFX files

3. **Database Storage** (`transactions.db`)
   - SQLite database as single source of truth
   - Transaction history with tags and learning rules
   - Import tracking and audit trail

4. **Analysis Interface** (LibreOffice Calc + Base Extension)
   - Direct SQL queries to database
   - Live financial reports and analysis
   - Pivot tables and data visualization

## Data Flow

```
Downloads/ExportedTransactions.ofx 
    ↓ (transaction_watcher.sh detects file)
Finances/transactions/MM-YYYY-transactions.ofx 
    ↓ (orrery.py processes with TUI)
SQLite Database (transactions.db)
    ↓ (after successful import + verification)
[OFX file deleted] ← Automatic cleanup
    ↓ (optional: LibreOffice Calc connection)
Live spreadsheet reports via database queries
```

## Technical Specifications

### Dependencies

**System Requirements:**
- Linux (Arch Linux tested)
- `inotify-tools` for file monitoring
- LibreOffice with Base extension for database connectivity

**Python Dependencies:**
- `ofxparse` - OFX file parsing
- `prompt-toolkit` - TUI framework
- `sqlite3` - Database operations (built-in)
- `curses` - Terminal UI (built-in)

### Database Schema

```sql
-- Core transaction data (enhanced for OFX compatibility)
CREATE TABLE transactions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    transaction_id TEXT UNIQUE NOT NULL,  -- FITID from OFX
    date DATE NOT NULL,                    -- DTPOSTED from OFX
    amount DECIMAL(10,2) NOT NULL,         -- TRNAMT from OFX
    description TEXT NOT NULL,             -- NAME from OFX
    memo TEXT,                            -- MEMO from OFX (often more detailed)
    account_id TEXT,                       -- ACCTID from OFX
    bank_id TEXT,                         -- BANKID from OFX
    account_type TEXT,                     -- ACCTTYPE from OFX (CHECKING, SAVINGS, etc.)
    transaction_type TEXT,                 -- TRNTYPE from OFX (DEBIT, CREDIT)
    balance DECIMAL(10,2),                 -- LEDGERBAL from OFX
    available_balance DECIMAL(10,2),       -- AVAILBAL from OFX
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- User-defined tags/categories
CREATE TABLE transaction_tags (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    transaction_id INTEGER NOT NULL,
    tag TEXT NOT NULL,
    confidence REAL DEFAULT 1.0,  -- For ML confidence scoring
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (transaction_id) REFERENCES transactions(id),
    UNIQUE(transaction_id, tag)
);

-- Learning rules (auto-tagging system)
CREATE TABLE transaction_rules (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    keyword TEXT NOT NULL,
    tags TEXT NOT NULL,  -- JSON array of tags
    pattern_type TEXT DEFAULT 'contains',  -- contains, regex, exact
    usage_count INTEGER DEFAULT 0,
    success_rate REAL DEFAULT 0.0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Import tracking (for cleanup verification)
CREATE TABLE import_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    source_file TEXT NOT NULL,
    import_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    transactions_imported INTEGER NOT NULL,
    import_status TEXT DEFAULT 'success',  -- success, partial, failed
    checksum TEXT,  -- For verification
    cleanup_date TIMESTAMP  -- When OFX file was deleted
);
```

### TUI Interface Design

Interactive transaction review for every transaction:

```
┌─────────────────────────────────────────────────────────────┐
│ Transaction Review - 1 of 15                               │
├─────────────────────────────────────────────────────────────┤
│ Date: 2024-01-15  Amount: -$45.67                         │
│ Description: AMAZON.COM AMZN.COM/BILL WA                  │
│                                                             │
│ Applied Rules:                                              │
│ ✓ Shopping (confidence: 0.95)                              │
│ ✓ Online (confidence: 0.90)                                │
│                                                             │
│ Current Tags: [Shopping, Online]                           │
│                                                             │
│ Actions:                                                    │
│ [1] Accept as-is    [2] Add tags    [3] Remove tags        │
│ [4] Skip for later  [5] Mark duplicate  [6] Custom input   │
│                                                             │
│ Choice: _                                                   │
└─────────────────────────────────────────────────────────────┘
```

### Background Scripts

**transaction_watcher.sh:**
- Monitors `~/Downloads` for `ExportedTransactions.ofx`
- Uses `inotifywait` for real-time file detection
- Triggers move script when file is detected
- Runs as systemd user service

**move_rename_downloaded_transactions.sh:**
- Moves OFX files to `/home/aaron/Documents/Finances/transactions/`
- Renames with format: `MM-YYYY-transactions.ofx`
- Creates target directory if needed
- Handles file conflicts with user prompts

## Setup Instructions

1. **Install system dependencies:**
   ```bash
   sudo pacman -S inotify-tools libreoffice-fresh
   ```

2. **Create project structure:**
   ```bash
   python3 -m venv venv
   source venv/bin/activate
   pip install -r requirements.txt
   ```

3. **Deploy scripts to production:**
   ```bash
   # Use deployment script to sync all files
   python deploy.py
   
   # Set up systemd user service
   systemctl --user enable transaction-watcher.service
   systemctl --user start transaction-watcher.service
   ```

4. **Verify deployment:**
   ```bash
   # Check that scripts are properly deployed
   ls -la ~/.local/bin/transaction_watcher.sh
   ls -la ~/.local/bin/orrery
   ```

5. **Initialize database:**
   ```bash
   orrery --init-db
   ```

## Usage

### Processing Transactions
```bash
orrery                    # Process all pending OFX files
orrery --file path/to.ofx # Process specific file
orrery --interactive      # Interactive mode with TUI
```

### Database Queries (LibreOffice Calc)
Connect LibreOffice Calc to `transactions.db` using Base extension:

```sql
-- Monthly spending by category
SELECT 
    strftime('%Y-%m', date) as month,
    tag,
    SUM(amount) as total_spent
FROM transactions t
JOIN transaction_tags tt ON t.id = tt.transaction_id
WHERE amount < 0
GROUP BY month, tag
ORDER BY month DESC, total_spent DESC;
```

## Script Organization & Deployment

### Development vs. Production Structure

**Development Directory** (`/home/aaron/Repos/github.com/Orrery/`):
```
/home/aaron/Repos/github.com/Orrery/
├── README.md
├── requirements.txt
├── orrery.py              # Main application
├── database.py            # Database operations
├── tui.py                 # Terminal user interface
├── rules.py               # Learning rules system
├── deploy.py              # Deployment script
├── scripts/
│   ├── transaction_watcher.sh
│   ├── move_rename_downloaded_transactions.sh
│   └── orrery              # Launcher script
└── venv/                  # Python virtual environment
```

**Production Executables** (`~/.local/bin/`):
```
~/.local/bin/
├── transaction_watcher.sh           # Copy (not symlink - background service)
├── move_rename_downloaded_transactions.sh  # Copy (not symlink - background service)
└── orrery                          # Symlink (interactive, can reload)
```

### Deployment Strategy

**Why Copies for Background Services:**
- Running processes hold file handles to the original file
- Symlinks don't automatically reload when target files change
- Background services need explicit restart to pick up changes
- Copies ensure stable execution

**Deployment Process:**
1. **Development**: Make changes in project directory
2. **Deploy**: Run `python deploy.py` to sync changes
3. **Restart Services**: Background services restart automatically
4. **Interactive Tools**: Symlinked tools update immediately

**Deployment Script Features:**
- Copy background service scripts to `~/.local/bin/`
- Create symlink for interactive `orrery` command
- Restart systemd services automatically
- Verify deployment success
- Handle permissions and ownership

## Development Status

**Current Phase:** Design Complete - Ready for Implementation

**Completed:**
- ✅ System architecture design
- ✅ Database schema specification  
- ✅ TUI interface design
- ✅ Background script integration
- ✅ LibreOffice Calc connectivity plan

**Next Implementation Steps:**
1. Create deployment script (`deploy.py`)
2. Create database initialization module
3. Implement OFX parsing and import logic
4. Build interactive TUI interface
5. Develop rule learning system
6. Add automatic cleanup functionality
7. Test LibreOffice Calc database connection

### Deployment Script (`deploy.py`)

The deployment script handles the complexity of managing background services:

```python
#!/usr/bin/env python3
"""
Deployment script for Orrery system.
Copies background service scripts and creates symlinks for interactive tools.
"""

import os
import shutil
import subprocess
from pathlib import Path

def deploy():
    """Deploy scripts to ~/.local/bin/ with proper strategy."""
    project_dir = Path(__file__).parent
    local_bin = Path.home() / '.local' / 'bin'
    local_bin.mkdir(parents=True, exist_ok=True)
    
    # Copy background service scripts (not symlinks)
    background_scripts = [
        'transaction_watcher.sh',
        'move_rename_downloaded_transactions.sh'
    ]
    
    for script in background_scripts:
        src = project_dir / 'scripts' / script
        dst = local_bin / script
        shutil.copy2(src, dst)
        os.chmod(dst, 0o755)
        print(f"[OK] Copied {script}")
    
    # Create symlink for interactive tool
    orrery_src = project_dir / 'scripts' / 'orrery'
    orrery_dst = local_bin / 'orrery'
    if orrery_dst.exists():
        orrery_dst.unlink()
    orrery_dst.symlink_to(orrery_src)
    print(f"[OK] Symlinked orrery")
    
    # Restart background services
    try:
        subprocess.run(['systemctl', '--user', 'restart', 'transaction-watcher.service'], 
                      check=True, capture_output=True)
        print("[OK] Restarted transaction-watcher service")
    except subprocess.CalledProcessError:
        print("[WARN] Could not restart service (may not be set up yet)")
    
    print("\n[SUCCESS] Deployment complete!")

if __name__ == "__main__":
    deploy()
```
