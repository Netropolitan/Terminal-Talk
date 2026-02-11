# Terminal Talk

Speech-to-Text and Text-to-Speech desktop tool for Windows.

The idea behind Terminal Talk is simple: if you can explain what you want in natural language, you can create it with AI. This app makes it easier to interact with your terminal, your text, and your workflow using just your voice.

## Features

- **Quick Dictation** (Ctrl+Shift+B): Hold to record, release to transcribe and auto-paste
- **Review Dictation** (Ctrl+Shift+N): Record, review and edit text before inserting
- **Read Aloud** (Ctrl+Shift+M): Select any text and have it read aloud with pause/resume
- **Recording Indicator**: Visual overlay showing elapsed recording time
- **Configurable Hotkeys**: Remap all shortcuts to your preference
- **System Tray**: Runs quietly in the background, always ready
- **Auto-Updates**: Monthly update checks via GitHub Releases

## Speech Engines

### Speech-to-Text (STT Tab)

| Engine | Description |
|--------|-------------|
| **Windows Speech Recognition** (default) | Free, offline, built into Windows 10/11 |
| **Whisper Server** | Connect to any OpenAI Whisper-compatible API (e.g., faster-whisper-server, Ollama). Supports API key authentication and remote model selection. |

### Text-to-Speech (TTS Tab)

| Engine | Description |
|--------|-------------|
| **Windows SAPI** (default) | Free, offline, multiple voices with speed and volume control |
| **TTS Server** | Connect to any OpenAI TTS-compatible API. Supports voice selection, speed control (0.25x-4.0x), and voice testing from settings. |

## Installation

### From Installer (Recommended)
1. Download `TerminalTalk-Setup.exe` from [Releases](https://github.com/Netropolitan/Terminal-Talk/releases)
2. Run the installer
3. Launch Terminal Talk from the Start Menu or system tray

### From Source
1. Install [AutoHotkey v2](https://www.autohotkey.com/)
2. Clone this repository
3. Run `src/main.ahk`

## Building

See [BUILDING.md](BUILDING.md) for compilation and installer instructions.

## Hotkeys

| Hotkey | Action |
|--------|--------|
| Ctrl+Shift+B | Quick STT (hold to record, release to transcribe) |
| Ctrl+Shift+N | Review STT (dictation box with edit before insert) |
| Ctrl+Shift+M | TTS (read selected text aloud) |
| Space | Pause/Resume TTS playback |

All hotkeys are configurable in Settings > General.

## Settings

Terminal Talk has a tabbed settings window:

| Tab | Purpose |
|-----|---------|
| **General** | Hotkeys, language, startup options, analytics |
| **STT** | Speech-to-Text engine selection and Whisper server config |
| **TTS** | Text-to-Speech engine selection, voice settings, server config |
| **About** | Version info, links, uninstall |
| **Settings** | Audio device selection, update checking |
| **Disclaimer** | Terms of use and privacy information |

## Privacy

- Audio recordings are temporary and deleted after transcription
- Windows Speech Recognition processes audio locally on your device
- Whisper server sends audio to your configured endpoint only
- Anonymous usage analytics can be disabled in Settings > General
- No audio data is stored permanently by this software
- API keys are encrypted using Windows DPAPI (per-user, per-machine)

## Requirements

- Windows 10 or 11
- Microphone (for STT features)
- Speakers (for TTS features)
- AutoHotkey v2 (only if running from source)

## License

CC BY-NC-ND 4.0 (Creative Commons Attribution-NonCommercial-NoDerivatives) - See [LICENSE](LICENSE)

## Developer

(c) 2026 Jamie Bykov-Brett - [Bykov-Brett Enterprises](https://bykovbrett.net/)

Built for [Netropolitan Academy](https://netropolitan.xyz/)
