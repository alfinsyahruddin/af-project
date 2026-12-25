# Desktop Packaging & Distribution

This reference provides production-ready packaging workflows for distributing native Rust + GPUI desktop applications across macOS, Windows, and Linux.

---

## 1. Multi-Platform Support Matrix

| Platform | Primary Output | Packaging Method | Prerequisites |
| :--- | :--- | :--- | :--- |
| **macOS** | `.app` bundle, `.dmg` | Shell scripts (`archive.sh`, `package.sh`), `hdiutil`, codesign | Xcode CLI tools, Apple Developer ID certificate (for notarization) |
| **Windows** | Setup `.exe` | Inno Setup (`installer.iss`), `build.rs` embedding `winresource` resources | Inno Setup 6+, MSVC compiler toolchain with the Windows SDK (release builds compile shaders with `fxc.exe`) |
| **Linux** | `.deb` package | Shell script (`package.sh`), `dpkg-deb`, freedesktop `.desktop` | Ubuntu/Debian environment with `build-essential`, `pkg-config`, `libfontconfig-dev`, `libxkbcommon-x11-dev`, `libx11-xcb-dev`, `libwayland-dev` |

---

### Local Scripts (`run.sh`, `test.sh`, `release.sh`)
Copy from [`templates/desktop/`](../../templates/desktop/) into the workspace root and replace `<app>` / `<AppName>`.

| Script | Does |
| :--- | :--- |
| `./run.sh` | Runs `<app>-desktop` in debug mode |
| `./test.sh` | Format check, Clippy, and workspace tests |
| `./release.sh [target]` | macOS only: builds the `.app` with `packaging/macos/archive.sh` and moves it to `/Users/Shared/data/af-project/`, replacing the previous build of the same app |

---

## 2. macOS Packaging Pipeline

Desktop apps on macOS require a valid `.app` bundle containing the binary, icons, `Info.plist`, and proper codesign entitlements.

### Directory Structure
```text
packaging/macos/
├── Info.plist.in       # Bundle identifier, version, executable name template
├── entitlements.plist  # Hardened runtime entitlements
├── archive.sh          # Target-specific .app bundle builder
└── package.sh          # DMG generator
```

### Key Packaging Steps (`archive.sh`)
```bash
#!/bin/bash
set -euo pipefail

TARGET="${1:-aarch64-apple-darwin}"
CRATE_NAME="<app>"      # Cargo package prefix: builds `<app>-desktop` (lowercase, kebab-case)
APP_NAME="<AppName>"    # User-facing bundle name: `<AppName>.app` (must match release.sh)
VERSION="0.1.0"
BUNDLE_ID="com.example.<app>"

echo "==> Building release binary for $TARGET..."
cargo build --release --locked --target "$TARGET" -p "$CRATE_NAME-desktop"

APP_BUNDLE="dist/$APP_NAME.app"
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

# 1. Copy binary
cp "target/$TARGET/release/$CRATE_NAME-desktop" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
chmod +x "$APP_BUNDLE/Contents/MacOS/$APP_NAME"

# 2. Copy App Icons & Assets
cp "assets/icons/app.icns" "$APP_BUNDLE/Contents/Resources/app.icns"

# 3. Generate Info.plist
sed -e "s/@APP_NAME@/$APP_NAME/g" \
    -e "s/@VERSION@/$VERSION/g" \
    -e "s/@BUNDLE_ID@/$BUNDLE_ID/g" \
    packaging/macos/Info.plist.in > "$APP_BUNDLE/Contents/Info.plist"

# 4. Ad-hoc or Developer ID Codesign
if [ -n "${MACOS_SIGNING_IDENTITY:-}" ]; then
    codesign --force --options runtime --sign "$MACOS_SIGNING_IDENTITY" \
        --entitlements packaging/macos/entitlements.plist "$APP_BUNDLE"
else
    codesign --force --deep --sign - "$APP_BUNDLE"
fi
```

### Packaging DMG (`package.sh`)
Uses the same variables as `archive.sh`:

```bash
hdiutil create -volname "$APP_NAME" \
    -srcfolder "$APP_BUNDLE" \
    -ov -format UDZO \
    "dist/$APP_NAME-$VERSION-$TARGET.dmg"
```

---

## 3. Windows Packaging Pipeline

Windows applications require embedded icons, version metadata in the executable PE header, and a professional Inno Setup installer.

### Embedding Windows Resources (`build.rs`)
Add the maintained `winresource` crate (the successor of the unmaintained `winres`) as a build dependency of `crates/<app>-desktop`, using the latest stable version:

```toml
[build-dependencies]
winresource = "0.1.34"
```

In `crates/<app>-desktop/build.rs`:
```rust
fn main() {
    // Checks the *target* OS, so cross-compiling from macOS/Linux still embeds resources.
    if std::env::var("CARGO_CFG_TARGET_OS").is_ok_and(|os| os == "windows") {
        let mut res = winresource::WindowsResource::new();
        // Paths are relative to this crate; assets live at the workspace root.
        res.set_icon("../../assets/icons/app.ico");
        res.set("ProductName", "<AppName>");
        res.set("FileDescription", "<AppName> Desktop Application");
        res.set("LegalCopyright", "Copyright (c) <year> <Owner>");
        if let Err(error) = res.compile() {
            // Surface in cargo output instead of silently shipping an icon-less binary.
            println!("cargo::warning=failed to compile Windows resources: {error}");
        }
    }
}
```

### Inno Setup Script (`packaging/windows/installer.iss`)
```iss
[Setup]
AppName=<AppName>
AppVersion=0.1.0
DefaultDirName={autopf}\<AppName>
DefaultGroupName=<AppName>
OutputBaseFilename=<AppName>-0.1.0-windows-setup
Compression=lzma2/max
SolidCompression=yes
SetupIconFile=..\..\assets\icons\app.ico
ArchitecturesInstallIn64BitMode=x64compatible

[Files]
Source: "..\..\target\release\<app>-desktop.exe"; DestDir: "{app}"; DestName: "<AppName>.exe"; Flags: ignoreversion
Source: "..\..\assets\*"; DestDir: "{app}\assets"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\<AppName>"; Filename: "{app}\<AppName>.exe"
Name: "{autodesktop}\<AppName>"; Filename: "{app}\<AppName>.exe"

[Run]
Filename: "{app}\<AppName>.exe"; Description: "{cm:LaunchProgram,<AppName>}"; Flags: nowait postinstall skipifsilent
```

---

## 4. Linux Packaging Pipeline

Linux distribution packages standard `.deb` bundles complying with XDG Base Directory and Freedesktop standards.

### Freedesktop Desktop Entry (`packaging/linux/<app>.desktop`)
```ini
[Desktop Entry]
Name=<AppName>
Comment=Native Desktop Application
Exec=<app>
Icon=<app>
Terminal=false
Type=Application
Categories=Utility;
StartupNotify=true
```

### Debian Package Assembly (`packaging/linux/package.sh`)
```bash
#!/bin/bash
set -euo pipefail

CRATE_NAME="<app>"   # Cargo package prefix (`<app>-desktop`)
APP_NAME="<app>"     # Debian package / executable name (lowercase)
VERSION="0.1.0"
ARCH="amd64"
PKG_DIR="dist/${APP_NAME}_${VERSION}_${ARCH}"

rm -rf "$PKG_DIR"
mkdir -p "$PKG_DIR/DEBIAN"
mkdir -p "$PKG_DIR/usr/bin"
mkdir -p "$PKG_DIR/usr/share/applications"
mkdir -p "$PKG_DIR/usr/share/icons/hicolor/256x256/apps"

# 1. Copy binary and desktop spec
cargo build --release --locked -p "$CRATE_NAME-desktop"
cp "target/release/$CRATE_NAME-desktop" "$PKG_DIR/usr/bin/$APP_NAME"
chmod 755 "$PKG_DIR/usr/bin/$APP_NAME"
cp "packaging/linux/$APP_NAME.desktop" "$PKG_DIR/usr/share/applications/"
cp "assets/icons/app-256.png" "$PKG_DIR/usr/share/icons/hicolor/256x256/apps/$APP_NAME.png"

# 2. Generate Debian Control File
cat <<EOF > "$PKG_DIR/DEBIAN/control"
Package: $APP_NAME
Version: $VERSION
Section: utils
Priority: optional
Architecture: $ARCH
Depends: libfontconfig1, libfreetype6, libxkbcommon0, libxkbcommon-x11-0, libxcb1, libwayland-client0, libvulkan1
Maintainer: <Owner> <owner@example.com>
Description: High performance native desktop application.
EOF

# 3. Build .deb package
dpkg-deb --build --root-owner-group "$PKG_DIR"
```
