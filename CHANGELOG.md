# Changelog

## [1.1.4] - 2026-02-12

### Added
- Tray click recording: left-click the system tray icon to start recording, press any key to stop, transcription copied to clipboard
- Tray menu "Record" / "Stop Recording" toggle item
- Recording notification (TrayTip) when any recording starts (quick STT, dictation box, tray recording)
- "Show recording notifications" setting in General tab (enabled by default, disables all non-error TrayTips)
- `HotkeyManager.HotkeyToString()` utility to convert AHK notation to human-readable format

### Changed
- Tray menu restructured: Record (top) -> Settings -> Exit
- Tray icon single left-click now starts recording (previously opened settings on double-click)

### Fixed
- Quick STT "too short" hint was hardcoded to "Ctrl+Shift+B" instead of showing the actual assigned hotkey
- Tray icon not changing to recording icon (TrayTip was resetting the icon; reordered to set icon after notification)
- "Not recording" error message changed to "Recording stopped"

## [1.1.2] - 2026-02-12

### Changed
- Tab order: Settings tab now before About tab (General, STT, TTS, Settings, About, Disclaimer)
- "Check for Updates" button moved from Settings tab to General tab and About tab
- Settings tab now contains only Audio Devices section
- STT engine dropdown widened for better readability
- TTS engine dropdown widened for better readability
- STT hint text now warns that Windows Speech Recognition has limited accuracy
- Hotkey hints added next to each shortcut (Hold whilst talking, Opens dictation box, Reads selected text)

### Fixed
- SAPI "Test Voice" button produced no audio due to COM object being garbage collected before async playback finished
- "The control is destroyed" error when reopening Settings from system tray (stale WhisperControls references not cleared between window sessions)

## [1.1.0] - 2026-02-11

### Changed
- Renamed "Models" tab to "STT" (Speech-to-Text) for clarity
- Renamed "Voice" tab to "TTS" (Text-to-Speech) for clarity
- Fixed layout overlap in STT tab where Connect button covered hint text
- TTS Server now always sends `model` field in API requests (fixes HTTP 422 errors)
- TTS Server now requests WAV format and detects audio format from Content-Type header
- TTS Server playback switched from MCI to Windows Media Player for reliable MP3/WAV/OGG support

### Added
- TTS Server voice testing from settings (Test Voice button)
- TTS Server speed control slider (0.25x to 4.0x)
- TTS Server speed sent to API as `speed` parameter (OpenAI TTS compatible)

## [1.0.0] - 2026-02-11

### Added
- Quick STT (Ctrl+Shift+B): Hold to record, release to transcribe and auto-paste
- Review STT (Ctrl+Shift+N): Dictation box with record/stop, editable text, insert and copy
- TTS (Ctrl+Shift+M): Read selected text aloud with pause/resume via Space
- Windows Speech Recognition (free, offline) as default STT engine
- Whisper server support (OpenAI-compatible API) with API key authentication
- Windows SAPI voices for TTS with voice selection, speed, and volume controls
- Server-based TTS support (OpenAI TTS-compatible API)
- Recording indicator overlay (bottom-right, shows elapsed time)
- Settings window with 6 tabs: General, STT, TTS, About, Settings, Disclaimer
- Configurable hotkeys for all three features
- Auto-update checking via GitHub Releases
- Anonymous usage analytics (opt-out available)
- Windows installer with setup wizard
- System tray integration
- DPAPI-encrypted API key storage
