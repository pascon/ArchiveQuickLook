<a href="https://www.buymeacoffee.com/michalsara" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-red.png" alt="Buy Me A Coffee" style="height: 60px !important;width: 217px !important;" ></a>

# ArchiveQuickLook

A macOS QuickLook extension that enables quick preview of archive file contents directly in Finder.

## Overview

ArchiveQuickLook adds native QuickLook support for compressed archive files on macOS. When you press the Space bar on an archive file in Finder, you can instantly see the list of files contained within, including their sizes, compressed sizes, and modification dates—all without extracting the archive.

![Screenshot](screenshot.png)

## Supported Formats

- **ZIP** (`.zip`)
- **TAR** (`.tar`, `.tar.gz`, `.tgz`, `.tar.xz`, `.txz`)
- **GZIP** (`.gz`)
- **XZ** (`.xz`)

## Features

- 📦 **Quick Preview**: View archive contents directly in Finder's QuickLook
- 📊 **Detailed Information**: See file names, sizes, compressed sizes, and modification dates
- 📁 **Folder Recognition**: Directories are clearly marked with folder icons
- ⚡ **Native Implementation**: Pure Swift implementation for optimal performance
- 🔒 **Secure**: No extraction required—view contents safely and quickly

## Installation

1. Download and drag&drop ArchiveQuickLook.app to Applications folder
2. Open the application at least once to activate the QuickLook extension
3. The extension is now active system-wide
4. In Finder, select any supported archive file and press Space to preview

> **Note**: You may need to grant the extension permission in System Settings > Privacy & Security > Extensions > Quick Look

## Building from source (signed with your own Apple Development key)

Requires Xcode. The project targets macOS 15.0+ on Apple Silicon (arm64).

```bash
build_dmg/build_signed.sh            # build, sign and verify
build_dmg/build_signed.sh --install  # install to ~/Applications and register the Quick Look extension
```

An Apple Development signature is not notarized, so Gatekeeper only lets it run from the exact
path where Xcode built/installed it (Xcode registers a local exception for that path). Do not copy
the app elsewhere (Finder, `cp`, `mv`, a DMG) — the copied extension is blocked at launch and Quick
Look keeps spinning. Always install with `--install`, which uses `xcodebuild install` into
`~/Applications`.

Signing uses automatic signing with the `DEVELOPMENT_TEAM` set in the project; override it with
`DEVELOPMENT_TEAM=XXXXXXXXXX build_dmg/build_signed.sh`. If you change the team, also change
`PRODUCT_BUNDLE_IDENTIFIER` to an ID your team can register.

## Technical Details

The extension uses:
- Native Swift implementation for ZIP archive parsing
- Foundation's compression framework for GZIP and XZ decompression
- Custom TAR format parser for TAR archives
- NSTableView for displaying archive contents in a clean, familiar interface

## Requirements

- macOS 15.0 (Sequoia) or later
- No external dependencies required

## License

This project is licensed under the GNU General Public License v3.0 - see the [LICENSE](LICENSE) file for details.

## Contributing

Contributions are welcome! Feel free to submit issues or pull requests.

## Privacy

ArchiveQuickLook operates entirely on your local machine. No data is sent to external servers, and no archive contents are stored or transmitted.

## 🧑‍💻 Author

- [More about the author](https://www.michalsara.cz)

## ☕ If you like this repository, you can **[buy me a coffee](https://www.buymeacoffee.com/michalsara)**. Thanks!
