# OmegaSyx's Adobe Cleaner

A single Windows batch file that removes what Adobe software leaves behind after you uninstall it: background services, update tasks, startup entries, program folders, settings and caches, shortcuts, and registry keys.

It **shows you everything it found first** and deletes nothing until you type `YES`.

> Not affiliated with, endorsed by, or supported by Adobe Inc. "Adobe" and "Acrobat" are trademarks of Adobe Inc., used here only to describe what this script cleans up.

## Before you run it

- **Uninstall every Adobe program first, Acrobat Reader included.** Adobe programs share the same folders, so anything still installed will break.
- If you had Creative Cloud, I recommend running Adobe's own free **Creative Cloud Cleaner Tool** first. It handles leftover entries in Windows' installed-apps list, which this script deliberately doesn't touch. Then run this script to sweep up the rest.
- If Windows still lists an Adobe program as installed, the script warns you and stops. You have to type `IGNORE` to carry on.

## How to use it

1. Download `OmegaSyx-Adobe-Cleaner.bat` from the [Releases page](https://github.com/omegasyx/omegasyx-adobe-cleaner/releases/latest).
2. Right-click it and choose **Run as administrator**.
3. If Windows shows "Windows protected your PC", click **More info**, then **Run anyway**. Windows does this for any batch file it doesn't recognise.
4. Read the list it shows. If it looks right, type `YES` and press Enter.
5. If any line says **[locked]**, restart your PC and run it again.

## What it removes

| Kind | Examples |
|---|---|
| Services | AdobeARMservice, AGSService, AGMService, AdobeUpdateService |
| Scheduled tasks | Any task with "Adobe" in its name (e.g. Adobe Acrobat Update Task) |
| Startup entries | Adobe ARM, Adobe Creative Cloud, AdobeGCInvoker, CCXProcess |
| Program folders | `Program Files\Adobe`, `Program Files (x86)\Adobe`, `Common Files\Adobe`, `ProgramData\Adobe` |
| Per-user folders (every account) | `AppData\Roaming\Adobe`, `AppData\Local\Adobe`, `AppData\LocalLow\Adobe`, `com.adobe.dunamis`, Adobe temp files |
| Shortcuts | Adobe items in the Start Menu and on desktops |
| Registry | `Software\Adobe` for the PC, for your account, and for every other account on the PC |

## What it never touches

Your own work. If it finds `Documents\Adobe` or `Creative Cloud Files`, it **only tells you where they are**. Check those yourself and delete them by hand if you don't need anything inside.

## Registry backups and restoring

Every registry key is exported to a `.reg` file before it's deleted. The backups go in an `Adobe-Cleanup-Backup` folder next to the batch file.

- **Backups without a name in the file name** (`registry-backup-1.reg`) are for the PC or your own account. Double-click one to put it back.
- **Backups with an account name** (`registry-backup-Alex-4.reg`) are for another account on the PC. To restore one, open Command Prompt as administrator and run:

  ```
  reg load HKU\OmegaSyxCleanup "C:\Users\Alex\NTUSER.DAT"
  reg import "registry-backup-Alex-4.reg"
  reg unload HKU\OmegaSyxCleanup
  ```

Once everything works normally for a week or so, you can delete the backup folder.

## Known limits

- Other accounts that are **signed in** while it runs (for example through fast user switching) are skipped, because Windows locks their registry. Sign them out and run it again.
- If you run it from a standard account by entering a *different* admin account's password, "your account" means that admin account. Your standard account is treated as another account (see above).
- It doesn't remove leftover entries in Windows' installed-apps list. Use Adobe's Creative Cloud Cleaner Tool for those.

## Disclaimer

This script deletes files and registry keys. It's provided as-is, with no warranty. Read the list before you type `YES`. See [LICENSE](LICENSE).
