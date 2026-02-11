# Building Terminal Talk

## Prerequisites

- [AutoHotkey v2](https://www.autohotkey.com/) installed to `C:\Program Files\AutoHotkey`
- The Ahk2Exe compiler (included with AutoHotkey v2)

## Compilation

### Quick Build

```
scripts\compile.bat
```

This compiles `src/main.ahk` into `build/TerminalTalk.exe`.

### Full Build

```
scripts\build-all.bat
```

## Output

- `build/TerminalTalk.exe` - Standalone executable
- `build/settings.default.ini` - Default configuration

## Installer

The installer (`installer/Setup.ahk`) must also be compiled separately:

```
Ahk2Exe /in installer\Setup.ahk /out build\installer\TerminalTalk-Setup.exe /base "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe"
```

Similarly for the uninstaller:

```
Ahk2Exe /in installer\Uninstall.ahk /out build\installer\Uninstall.exe /base "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe"
```
