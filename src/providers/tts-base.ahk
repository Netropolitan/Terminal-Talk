#Requires AutoHotkey v2.0

/**
 * TTSBase - Abstract base class for Text-to-Speech providers
 */
class TTSBase {
    Name := "Base"
    IsSpeaking := false
    IsPaused := false

    /**
     * Speak text aloud
     * @param text Text to speak
     * @returns {Object} {success: bool, error: string}
     */
    Speak(text) {
        return {success: false, error: "Not implemented"}
    }

    /**
     * Pause speech
     */
    Pause() {
    }

    /**
     * Resume speech
     */
    Resume() {
    }

    /**
     * Stop speech immediately
     */
    Stop() {
    }

    /**
     * Check if speech has finished naturally
     * @returns {Boolean}
     */
    IsFinished() {
        return true
    }

    /**
     * Get available voices
     * @returns {Array} Array of {name, id} objects
     */
    GetVoices() {
        return []
    }

    /**
     * Test if provider is available
     * @returns {Object} {available: bool, error: string}
     */
    TestConnection() {
        return {available: false, error: "Not implemented"}
    }
}
