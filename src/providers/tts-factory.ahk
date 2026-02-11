#Requires AutoHotkey v2.0

/**
 * TTSFactory - Creates TTS provider instances based on configuration
 */
class TTSFactory {
    /**
     * Create a TTS provider based on engine name
     * @param config ConfigManager instance
     * @param engine Engine name ("windows" or "server"), empty = use default
     * @returns {TTSBase} Provider instance
     */
    static Create(config, engine := "") {
        if engine = ""
            engine := config.Get("TTS", "DefaultEngine", "windows")

        switch StrLower(engine) {
            case "server":
                baseUrl := config.Get("TTS_Server", "BaseUrl", "")
                voice := config.Get("TTS_Server", "Voice", "")
                apiKey := CredentialManager.Retrieve("tts_server")
                return TTSServer(baseUrl, voice, "", apiKey)

            default:
                voiceName := config.Get("TTS_Windows", "Voice", "")
                rate := Integer(config.Get("TTS_Windows", "Rate", "0"))
                volume := Integer(config.Get("TTS_Windows", "Volume", "100"))
                outputDevice := config.Get("Audio", "OutputDevice", "")
                return TTSWindows(voiceName, rate, volume, outputDevice)
        }
    }

    /**
     * Get list of available engine names
     * @returns {Array}
     */
    static GetEngines() {
        return ["windows", "server"]
    }

    /**
     * Get display name for engine
     * @param engine Engine identifier
     * @returns {String}
     */
    static GetDisplayName(engine) {
        switch StrLower(engine) {
            case "windows": return "Windows SAPI (Free)"
            case "server": return "TTS Server"
            default: return engine
        }
    }
}
