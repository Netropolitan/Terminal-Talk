#Requires AutoHotkey v2.0
#SingleInstance Force

; Set DPI awareness before any GUI operations
DllCall("SetThreadDpiAwarenessContext", "ptr", -4, "ptr")

; Compiler directives for EXE
;@Ahk2Exe-SetName Terminal Talk
;@Ahk2Exe-SetDescription Speech-to-Text and Text-to-Speech tool
;@Ahk2Exe-SetVersion 1.1.3
;@Ahk2Exe-SetCopyright Copyright (c) 2026 Jamie Bykov-Brett
;@Ahk2Exe-SetCompanyName Bykov-Brett Enterprises

; Core libraries
#Include lib\cJson.ahk
#Include lib\cursor.ahk
#Include core\config.ahk
#Include core\http.ahk
#Include core\selection.ahk
#Include core\credentials.ahk
#Include core\audio.ahk
#Include core\hotkeys.ahk
#Include core\orchestrator.ahk
#Include core\updater.ahk

; Providers
#Include providers\stt-base.ahk
#Include providers\stt-windows.ahk
#Include providers\stt-whisper.ahk
#Include providers\stt-factory.ahk
#Include providers\tts-base.ahk
#Include providers\tts-windows.ahk
#Include providers\tts-server.ahk
#Include providers\tts-factory.ahk

; UI
#Include ui\recording-indicator.ahk
#Include ui\dictation-box.ahk
#Include ui\tray.ahk
#Include ui\theme.ahk
#Include ui\settings-models.ahk
#Include ui\settings-voice.ahk
#Include ui\settings.ahk

; Application initialization
global AppConfig := ConfigManager()

; Initialize theme manager
ThemeManager.Load(AppConfig)

; Initialize orchestrator
Orchestrator.Initialize(AppConfig)

; Initialize hotkeys
HotkeyManager.Initialize(
    () => Orchestrator.OnQuickSTTDown(),
    () => Orchestrator.OnQuickSTTUp(),
    () => Orchestrator.OnReviewSTT(),
    () => Orchestrator.OnTTS(),
    AppConfig
)

; Initialize system tray
TrayManager.Initialize()

; Check if this is the first launch
isFirstLaunch := AppConfig.Get("General", "FirstLaunch", "1") = "1"

; Initialize automatic update checking and analytics
UpdateManager.InitializeAutoCheck(AppConfig, isFirstLaunch)

; Mark first launch as done
AppConfig.Set("General", "FirstLaunch", "0")

; Check if started from Windows startup
isStartupLaunch := false
for arg in A_Args {
    if (arg = "/startup" || arg = "-startup" || arg = "--startup") {
        isStartupLaunch := true
        break
    }
}

; Check if should start minimized
startMinimized := AppConfig.Get("General", "StartMinimized", "0") = "1"

; Show settings window based on launch context
if isStartupLaunch {
    if !startMinimized {
        SetTimer () => SettingsWindow.Show(), -200
    }
} else {
    SetTimer () => SettingsWindow.Show(), -200
}

; Clean up old temp files on startup
AudioRecorder.CleanupTempFiles()

; Keep script running
Persistent
