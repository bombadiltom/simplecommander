# SimpleCommander

SimpleCommander is a free dual-pane file manager for macOS, in the tradition of Norton Commander and Total Commander.
It runs natively on Apple Silicon and Intel Macs (macOS 12 or later).

> [!NOTE]
> **SimpleCommander is a modified version of [Nimble Commander](https://github.com/mikekazakov/nimble-commander)**
> by Michael Kazakov, which is no longer actively maintained.
> This fork was started in December 2026 and is maintained independently by Tom Lorenz.
> It is not affiliated with or endorsed by the original author.
> Please report problems with SimpleCommander here, not to the Nimble Commander project.

![SimpleCommander with its default settings: Classic theme, Full view and the volumes bar](Docs/simplecommander.png)

## Changes compared to Nimble Commander

Based on Nimble Commander 1.9.0 (upstream commit `16cbd2d8f`). Changes since then:

* **Volumes bar** – a row of buttons above each file panel, one per mounted volume, like the drive bar in
  Total Commander. Clicking a button opens that volume in the panel; the current volume is highlighted.
  View > Show/Hide Volumes Bar turns it on or off. It uses the colors of the active theme.
* **Copy Name / Copy Path** – both are always shown in the file context menu (Copy Path used to be hidden behind ⌥).
* **Classic look by default** – the Classic theme (also for automatic light/dark switching) and the Full view are
  the defaults, and the Name column in list views stretches to the full panel width. Hidden files are hidden by default, as in Finder.
* **Clickable path** – click a folder in the path above a panel to go up to it, also out of archives.
* **Admin Mode at startup** – Admin Mode (privileged file operations) can turn on automatically when the app starts,
  confirmed with Touch ID or the account password. Off by default; turn it on in Settings > General > Admin Mode.
* **Own identity** – new app name, app icon, bundle identifier (`io.github.bombadiltom.SimpleCommander`) and privileged helper,
  so SimpleCommander can be installed next to Nimble Commander without conflicts.
* **No automatic updates** – the upstream Sparkle update feed is removed, since it would replace SimpleCommander
  with Nimble Commander.

See [WHATS_NEW.md](WHATS_NEW.md) for the release notes and the [Git history](https://github.com/bombadiltom/simplecommander/commits/main).

## Installation

Install with [Homebrew](https://brew.sh):

```bash
brew tap bombadiltom/tap
brew trust --cask bombadiltom/tap/simplecommander
brew install --cask bombadiltom/tap/simplecommander
```

Homebrew only loads casks from third-party taps once you trust them, which is what the `brew trust` line does.
Or download the `.dmg` from the [latest release](https://github.com/bombadiltom/simplecommander/releases/latest)
and drag SimpleCommander to Applications.
Both are signed with a Developer ID and notarized by Apple, so the app opens without warnings.

More about the app: [www.idiotentruppe.de/apps/simplecommander](https://www.idiotentruppe.de/apps/simplecommander/)

## Documentation

The user guide of Nimble Commander also applies to SimpleCommander: [Help.md](Docs/Help.md).
Release notes of the upstream versions are in [WHATS_NEW.md](WHATS_NEW.md).

## Building from Source

You need Xcode 27.2 or later. General notes on the code base are in [Building.md](Docs/Building.md).

**Unsigned build** (quickest; everything works except Admin Mode):

```sh
xcodebuild -project Source/NimbleCommander/NimbleCommander.xcodeproj \
  -scheme NimbleCommander-Unsigned -configuration Release \
  -derivedDataPath build/DerivedData ONLY_ACTIVE_ARCH=NO \
  CODE_SIGNING_ALLOWED=NO CODE_SIGN_IDENTITY= DEVELOPMENT_TEAM= build
```

**Signed build with Admin Mode** (`NimbleCommander-NonMAS` scheme, produces `SimpleCommander.app`):
Admin Mode uses a privileged helper, which macOS only installs for apps signed with a Developer ID certificate.
The project is set up for the maintainer's certificate. To sign with your own, replace the team ID `K6QN2C7Q55`
and the certificate name `Developer ID Application: Tom Lorenz (K6QN2C7Q55)` in:

* `Source/NimbleCommander/NimbleCommander.xcodeproj/project.pbxproj` (`DEVELOPMENT_TEAM`)
* `Source/NimbleCommander/NimbleCommander/Resources/NimbleCommander-NonMAS-Info.plist` (`SMPrivilegedExecutables`)
* `Source/RoutedIO/source/PrivilegedIOHelper-Info.plist` (`SMAuthorizedClients`)
* `Source/RoutedIO/source/PrivilegedIOHelper.cpp` (`g_SignatureRequirement`)

Then build:

```sh
xcodebuild -project Source/NimbleCommander/NimbleCommander.xcodeproj \
  -scheme NimbleCommander-NonMAS -configuration Release \
  -derivedDataPath build/DerivedData ONLY_ACTIVE_ARCH=NO build
```

Both builds are universal binaries (Apple Silicon and Intel).

## Contributing

Contributions are welcome, including ones written with the help of LLMs. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

SimpleCommander is free software, distributed under the
[GNU General Public License version 3](LICENSE.md), the same license as Nimble Commander.

* Copyright (C) 2013-2026 Michael Kazakov (original Nimble Commander)
* Modifications Copyright (C) 2026 Tom Lorenz

This program comes with ABSOLUTELY NO WARRANTY. Bundled third-party libraries keep their own licenses,
see [3rd_Party](3rd_Party/README.md).

"Nimble Commander" is the name of the original project. SimpleCommander is an independent fork of it; texts inside
the app that still mention Nimble Commander refer to that origin.
