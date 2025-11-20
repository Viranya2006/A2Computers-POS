# Creating an Installer for A2 Computer Systems

## Option 1: Using Inno Setup (Recommended)

### Prerequisites
1. Build the application first:
   ```bash
   flutter build windows
   ```

2. Download and install Inno Setup:
   - Visit: https://jrsoftware.org/isinfo.php
   - Download and install Inno Setup (free)

### Steps
1. Open `installer.iss` in Inno Setup Compiler
2. Click "Build" → "Compile" (or press F9)
3. The installer will be created in the `installer` folder as `A2ComputerSystems_Setup.exe`

### Alternative: Command Line
If Inno Setup is installed and added to PATH:
```bash
iscc installer.iss
```

## Option 2: Using MSIX (Windows Store Format)

The MSIX package requires certificate signing. For development/testing:

1. Install the `msix` package (already added to pubspec.yaml)
2. Create a self-signed certificate or use a test certificate
3. Run:
   ```bash
   dart run msix:create
   ```

## What the Installer Includes

- All application files from `build\windows\x64\runner\Release\`
- Desktop shortcut (optional)
- Start menu entry
- Uninstaller
- Automatic installation to Program Files

## Installer Location

After compilation, the installer will be at:
```
installer\A2ComputerSystems_Setup.exe
```

