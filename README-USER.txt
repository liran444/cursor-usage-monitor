Cursor Usage Monitor (unofficial — not affiliated with Grok Build, Cursor, or Anysphere)
==========================================================================================

This app shows your Grok Build usage (the editor formerly called Cursor) in the
system tray and a small desktop widget. It still signs in via cursor.com.
It is free software; the maintainer does not collect your data.

INSTALL (quick)
---------------
Windows: Run CursorUsageSetup-....exe and follow the wizard.
macOS:   Open CursorUsage-....pkg and follow Installer.
Linux:   Run CursorUsageSetup-....run (allow executing if your browser saved it without execute permission).

FIRST RUN
---------
If you are logged in to cursor.com in a supported browser, the app may read that
browser's cursor.com session cookie locally and save it on this PC (see PRIVACY.md).
You can also use the tray menu: Set token...

PRIVACY AND DISCLAIMER
----------------------
PRIVACY.md    — what is stored on your PC and what is sent to cursor.com only.
DISCLAIMER.md — no warranty; unofficial tool; use at your own risk.
LICENSE       — MIT (application source).
THIRD_PARTY_NOTICES.md — Qt and other bundled libraries.

(On Windows these files are in the install folder. On Linux they are in the .run
 archive. On macOS see the GitHub Release or project repository.)

SECURITY
--------
Your session token is like a password. Do not share it or paste it into bug reports.

UNINSTALL
---------
See docs/UNINSTALL.md or use Settings / Apps on Windows, remove the app on macOS, or run uninstall.sh on Linux.
