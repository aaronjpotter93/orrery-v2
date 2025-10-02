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
        if src.exists():
            shutil.copy2(src, dst)
            os.chmod(dst, 0o755)
            print(f"[OK] Copied {script}")
        else:
            print(f"[ERROR] Source script not found: {src}")
    
    # Create symlink for interactive tool
    orrery_src = project_dir / 'scripts' / 'orrery'
    orrery_dst = local_bin / 'orrery'
    if orrery_src.exists():
        if orrery_dst.exists():
            orrery_dst.unlink()
        orrery_dst.symlink_to(orrery_src)
        print(f"[OK] Symlinked orrery")
    else:
        print(f"[ERROR] Source orrery script not found: {orrery_src}")
    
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
