#Requires AutoHotkey v2.0

/**
 * HotkeyManager - Manages Terminal Talk hotkeys
 *
 * Three hotkeys:
 * - Quick STT (Ctrl+Shift+B): Hold to record, release to transcribe + paste
 * - Review STT (Ctrl+Shift+N): Opens dictation box
 * - TTS (Ctrl+Shift+M): Reads selected text aloud
 */
class HotkeyManager {
    static CurrentQuickSTTKey := ""
    static CurrentReviewSTTKey := ""
    static CurrentTTSKey := ""
    static QuickSTTCallback := ""
    static QuickSTTUpCallback := ""
    static ReviewSTTCallback := ""
    static TTSCallback := ""

    /**
     * Initialize hotkeys from config
     * @param onQuickSTT Callback for quick STT key down
     * @param onQuickSTTUp Callback for quick STT key release
     * @param onReviewSTT Callback for review STT
     * @param onTTS Callback for TTS
     * @param config ConfigManager instance
     */
    static Initialize(onQuickSTT, onQuickSTTUp, onReviewSTT, onTTS, config) {
        this.QuickSTTCallback := onQuickSTT
        this.QuickSTTUpCallback := onQuickSTTUp
        this.ReviewSTTCallback := onReviewSTT
        this.TTSCallback := onTTS

        ; Read hotkeys from config
        quickKey := config.Get("Hotkeys", "QuickSTT", "^+b")
        reviewKey := config.Get("Hotkeys", "ReviewSTT", "^+n")
        ttsKey := config.Get("Hotkeys", "TTS", "^+m")

        ; Register hotkeys
        this.RegisterQuickSTT(quickKey)
        this.RegisterReviewSTT(reviewKey)
        this.RegisterTTS(ttsKey)
    }

    /**
     * Register Quick STT hotkey (hold-to-record)
     * Registers both key-down and key-up events
     */
    static RegisterQuickSTT(key) {
        try {
            ; Unregister old bindings
            if this.CurrentQuickSTTKey != "" {
                try Hotkey(this.CurrentQuickSTTKey, "Off")
                try Hotkey(this.CurrentQuickSTTKey " Up", "Off")
            }

            ; Register key down
            Hotkey(key, (*) => this.QuickSTTCallback.Call())
            ; Register key up for hold-to-record
            Hotkey(key " Up", (*) => this.QuickSTTUpCallback.Call())

            this.CurrentQuickSTTKey := key
        } catch as e {
            ; Silently fail - invalid hotkey
        }
    }

    /**
     * Register Review STT hotkey
     */
    static RegisterReviewSTT(key) {
        try {
            if this.CurrentReviewSTTKey != ""
                try Hotkey(this.CurrentReviewSTTKey, "Off")

            Hotkey(key, (*) => this.ReviewSTTCallback.Call())
            this.CurrentReviewSTTKey := key
        }
    }

    /**
     * Register TTS hotkey
     */
    static RegisterTTS(key) {
        try {
            if this.CurrentTTSKey != ""
                try Hotkey(this.CurrentTTSKey, "Off")

            Hotkey(key, (*) => this.TTSCallback.Call())
            this.CurrentTTSKey := key
        }
    }

    /**
     * Convert AHK hotkey notation to human-readable string
     * e.g., "^+b" -> "Ctrl+Shift+B"
     */
    static HotkeyToString(key) {
        display := ""
        remaining := key

        ; Parse modifier prefixes
        loop {
            if SubStr(remaining, 1, 1) = "^" {
                display .= "Ctrl+"
                remaining := SubStr(remaining, 2)
            } else if SubStr(remaining, 1, 1) = "+" {
                display .= "Shift+"
                remaining := SubStr(remaining, 2)
            } else if SubStr(remaining, 1, 1) = "!" {
                display .= "Alt+"
                remaining := SubStr(remaining, 2)
            } else if SubStr(remaining, 1, 1) = "#" {
                display .= "Win+"
                remaining := SubStr(remaining, 2)
            } else {
                break
            }
        }

        ; Capitalize the base key
        display .= StrUpper(remaining)
        return display
    }

    /**
     * Update a hotkey binding and save to config
     * @param which "QuickSTT", "ReviewSTT", or "TTS"
     * @param newKey New hotkey string
     * @param config ConfigManager instance
     */
    static UpdateBinding(which, newKey, config) {
        if newKey = ""
            return

        switch which {
            case "QuickSTT":
                this.RegisterQuickSTT(newKey)
                config.Set("Hotkeys", "QuickSTT", newKey)
            case "ReviewSTT":
                this.RegisterReviewSTT(newKey)
                config.Set("Hotkeys", "ReviewSTT", newKey)
            case "TTS":
                this.RegisterTTS(newKey)
                config.Set("Hotkeys", "TTS", newKey)
        }
    }
}
