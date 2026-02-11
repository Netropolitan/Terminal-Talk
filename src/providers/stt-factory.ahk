#Requires AutoHotkey v2.0

/**
 * STTFactory - Creates STT provider instances based on configuration
 */
class STTFactory {
    /**
     * Create an STT provider based on engine name
     * @param config ConfigManager instance
     * @param engine Engine name ("windows" or "whisper"), empty = use default
     * @returns {STTBase} Provider instance
     */
    static Create(config, engine := "") {
        if engine = ""
            engine := config.Get("STT", "DefaultEngine", "windows")

        switch StrLower(engine) {
            case "whisper":
                baseUrl := config.Get("STT_Whisper", "BaseUrl", "http://localhost:8080")
                model := config.Get("STT_Whisper", "Model", "whisper-1")
                apiKey := CredentialManager.Retrieve("stt_whisper")
                return STTWhisper(baseUrl, model, apiKey)

            default:
                return STTWindows()
        }
    }

    /**
     * Get list of available engine names
     * @returns {Array} Engine names
     */
    static GetEngines() {
        return ["windows", "whisper"]
    }

    /**
     * Get display name for engine
     * @param engine Engine identifier
     * @returns {String} Display name
     */
    static GetDisplayName(engine) {
        switch StrLower(engine) {
            case "windows": return "Windows Speech Recognition (Free)"
            case "whisper": return "Whisper Server"
            default: return engine
        }
    }
}
