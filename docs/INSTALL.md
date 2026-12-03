# Install Cursor Usage Monitor

Download **one installer** for your operating system from the latest
**[GitHub Release](https://github.com/liran444/cursor-usage-monitor/releases)**.
Installers are free; you do not need to install Python or Qt.

| OS | Installer file | What to do |
|----|----------------|------------|
| **Windows** | `CursorUsageSetup-{version}-x64.exe` | Double-click, follow the wizard. Confirm if prompted to install the Microsoft Visual C++ runtime. |
| **macOS** | `CursorUsage-{version}-macos-{arch}.pkg` | Double-click, follow **Installer.app**. If macOS blocks the app, right-click the app in Applications → **Open** once. |
| **Linux** | `CursorUsageSetup-{version}-linux-x86_64.run` | **x86_64 only.** Supported baseline: **glibc 2.35+** (e.g. Ubuntu 22.04 LTS and newer). Mark as executable if needed, then double-click or run `./CursorUsageSetup-....run`. The installer checks glibc compatibility and runs a short launch test on the payload before copying files or reporting success. Confirm when asked to install optional system libraries (tray/keyring). |

Frozen Linux builds bundle Qt/glib libraries from the CI build host; they are **glibc-sensitive**. Installing distro packages such as `libglib2.0-0` does not fix a mismatch when bundled libraries need a newer glibc than your system provides.

**If the installer blocks or the app fails to start:** install from source instead — see [DEVELOPMENT.md](DEVELOPMENT.md) (`pip install -e ".[dev]"`, then `cursor-usage tray`). That uses your system glibc and PySide6 wheels for your distro.

Tagged pushes (`v*`) build installers in CI and publish them on GitHub Releases.
You can also download artifacts from the **Release build** workflow run (see [DEVELOPMENT.md](DEVELOPMENT.md)).

Legal docs: [PRIVACY.md](PRIVACY.md), [DISCLAIMER.md](DISCLAIMER.md), [THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md), and [LICENSE](../LICENSE). Windows installs include these files in the app folder; Linux `.run` bundles them in the installer archive; macOS users can read them on the GitHub Release or in the repository.

## After install

- **Windows:** Start Menu → **Cursor Usage** (`cursor-usage.exe` in `Program Files\Cursor Usage\`).
- **macOS:** Applications → **Cursor Usage** (menu bar tray).
- **Linux:** Applications menu → **Cursor Usage**, or `cursor-usage` on PATH (`~/.local/bin`).

## Authentication

See [AUTH.md](AUTH.md) for session token import and manual setup.

## Uninstall

See [UNINSTALL.md](UNINSTALL.md).

## Platform notes

See [platforms.md](platforms.md) for tray behavior, notifications, Wayland, and permissions.
