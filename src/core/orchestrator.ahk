#Requires AutoHotkey v2.0

/**
 * Orchestrator - Coordinates speech flows for Terminal Talk
 *
 * Manages three workflows:
 * 1. Quick STT: hold-to-record -> transcribe -> auto-paste
 * 2. Review STT: open dictation box -> record/stop -> edit -> insert
 * 3. TTS: select text -> read aloud with pause/resume/stop
 */
class Orchestrator {
    static Config := ""
    static STTProvider := ""
    static TTSProvider := ""
    static IsProcessing := false
    static TTSMonitorTimer := 0
    static SpaceHotkeyActive := false

    /**
     * Initialize orchestrator with config
     */
    static Initialize(config) {
        this.Config := config
        this.RefreshProviders()
    }

    /**
     * Refresh STT and TTS providers from config
     */
    static RefreshProviders() {
        try {
            this.STTProvider := STTFactory.Create(this.Config)
        } catch {
            this.STTProvider := STTWindows()
        }

        try {
            this.TTSProvider := TTSFactory.Create(this.Config)
        } catch {
            this.TTSProvider := ""
        }
    }

    ; ========================
    ; QUICK STT (Hold to Record)
    ; ========================

    /**
     * Quick STT key pressed (start recording)
     * Ignores auto-repeat when already recording
     */
    static OnQuickSTTDown() {
        ; Ignore auto-repeat key events and concurrent processing
        if AudioRecorder.IsRecording || this.IsProcessing
            return

        ; Check microphone
        if !AudioRecorder.HasMicrophone() {
            TrayTip("No microphone detected", "Terminal Talk", 2)
            return
        }

        ; Start recording
        result := AudioRecorder.StartRecording()
        if !result.success {
            TrayTip(result.error, "Terminal Talk", 2)
            return
        }

        ; Show recording indicator and change tray icon
        RecordingIndicator.Show()
        TrayManager.SetRecording()
    }

    /**
     * Quick STT key released (stop recording, transcribe, paste)
     */
    static OnQuickSTTUp() {
        if !AudioRecorder.IsRecording
            return

        ; Stop recording and restore tray icon
        recResult := AudioRecorder.StopRecording()
        RecordingIndicator.Hide()
        TrayManager.SetDefault()

        if !recResult.success {
            if recResult.error = "too_short" {
                ; Quick tap - show hint instead of silently ignoring
                TrayTip("Hold Ctrl+Shift+B to record", "Terminal Talk", 1)
            } else {
                TrayTip(recResult.error, "Terminal Talk", 2)
            }
            return
        }

        ; Transcribe
        this.IsProcessing := true
        SetTimer(() => this.DoQuickTranscribe(recResult.filePath), -1)
    }

    /**
     * Perform transcription and paste (runs async via timer)
     */
    static DoQuickTranscribe(filePath) {
        language := this.Config.Get("General", "Language", "en-US")
        result := this.STTProvider.Transcribe(filePath, language)

        ; Clean up temp file
        try FileDelete(filePath)

        this.IsProcessing := false

        if !result.success {
            if result.error = "No speech detected"
                TrayTip("No speech detected", "Terminal Talk", 1)
            else
                TrayTip(result.error, "Terminal Talk", 2)
            return
        }

        ; Paste transcribed text at cursor
        TextSelection.ReplaceSelectedText(result.text)
    }

    ; ========================
    ; REVIEW STT (Dictation Box)
    ; ========================

    /**
     * Open Review STT dictation box
     */
    static OnReviewSTT() {
        if this.IsProcessing
            return

        DictationBox.Show(this.Config, this.STTProvider)
    }

    ; ========================
    ; TTS (Text to Speech)
    ; ========================

    /**
     * TTS hotkey pressed
     */
    static OnTTS() {
        ; If already speaking, stop
        if this.TTSProvider && this.TTSProvider.IsSpeaking {
            this.StopTTS()
            return
        }

        ; Get selected text
        result := TextSelection.GetSelectedText()
        if !result.success {
            TrayTip("No text selected", "Terminal Talk", 1)
            return
        }

        ; Refresh TTS provider in case settings changed
        try {
            this.TTSProvider := TTSFactory.Create(this.Config)
        } catch as e {
            TrayTip("TTS error: " e.Message, "Terminal Talk", 2)
            return
        }

        ; Start speaking
        speakResult := this.TTSProvider.Speak(result.text)
        if !speakResult.success {
            TrayTip(speakResult.error, "Terminal Talk", 2)
            return
        }

        ; Register Space hotkey for pause/resume
        this.RegisterTTSControls()

        ; Start monitoring for speech completion
        this.TTSMonitorTimer := SetTimer(() => this.MonitorTTS(), 100)
    }

    /**
     * Register temporary hotkeys during TTS playback
     */
    static RegisterTTSControls() {
        if this.SpaceHotkeyActive
            return
        try {
            Hotkey("Space", (hk) => this.TogglePauseTTS(), "On")
            this.SpaceHotkeyActive := true
        }
    }

    /**
     * Unregister temporary TTS hotkeys
     */
    static UnregisterTTSControls() {
        if !this.SpaceHotkeyActive
            return
        try {
            Hotkey("Space", "Off")
            this.SpaceHotkeyActive := false
        }
    }

    /**
     * Toggle pause/resume TTS
     */
    static TogglePauseTTS() {
        if !this.TTSProvider
            return

        if this.TTSProvider.IsPaused {
            this.TTSProvider.Resume()
            TrayTip("Resumed", "Terminal Talk", 1)
        } else {
            this.TTSProvider.Pause()
            TrayTip("Paused - Press Space to resume", "Terminal Talk", 1)
        }
    }

    /**
     * Stop TTS and clean up
     */
    static StopTTS() {
        if this.TTSMonitorTimer
            SetTimer(this.TTSMonitorTimer, 0)

        this.UnregisterTTSControls()

        if this.TTSProvider
            this.TTSProvider.Stop()
    }

    /**
     * Monitor TTS for natural completion (runs on 100ms timer)
     */
    static MonitorTTS() {
        if !this.TTSProvider || this.TTSProvider.IsFinished() {
            ; Speech finished naturally
            this.StopTTS()
        }
    }
}
