#Requires AutoHotkey v2.0

/**
 * STTWhisper - OpenAI Whisper-compatible STT via API
 *
 * Supports: OpenAI API, local faster-whisper-server, any Whisper-compatible endpoint.
 * API: POST /v1/audio/transcriptions (multipart/form-data)
 */
class STTWhisper extends STTBase {
    Name := "Whisper"
    BaseUrl := ""
    Model := "whisper-1"
    ApiKey := ""

    __New(baseUrl := "", model := "", apiKey := "") {
        this.BaseUrl := baseUrl
        this.Model := model != "" ? model : "whisper-1"
        this.ApiKey := apiKey
    }

    /**
     * Transcribe WAV file using Whisper API
     * @param filePath Path to WAV file
     * @param language Language code (e.g., "en")
     * @returns {Object} {success: bool, text: string, error: string}
     */
    Transcribe(filePath, language := "en") {
        if !FileExist(filePath)
            return {success: false, text: "", error: "Audio file not found"}

        if this.BaseUrl = ""
            return {success: false, text: "", error: "Whisper server URL not configured"}

        try {
            url := RTrim(this.BaseUrl, "/") "/v1/audio/transcriptions"

            ; Build fields
            fields := Map()
            fields["model"] := this.Model
            if language != ""
                fields["language"] := SubStr(language, 1, 2)  ; Use 2-letter code

            ; Build headers
            headers := Map()
            if this.ApiKey != ""
                headers["Authorization"] := "Bearer " this.ApiKey

            ; Send multipart request
            response := HttpClient.PostMultipart(url, fields, filePath, "file", headers)

            if response.error != ""
                return {success: false, text: "", error: response.error}

            if response.status >= 200 && response.status < 300 {
                ; Parse JSON response
                try {
                    data := JSON.Load(response.body)
                    text := ""
                    if data is Map {
                        text := data.Has("text") ? data["text"] : ""
                    } else {
                        text := data.HasProp("text") ? data.text : ""
                    }

                    if text = ""
                        return {success: false, text: "", error: "No speech detected"}

                    return {success: true, text: Trim(text), error: ""}
                } catch as e {
                    ; Response might be plain text
                    if response.body != ""
                        return {success: true, text: Trim(response.body), error: ""}
                    return {success: false, text: "", error: "Failed to parse response"}
                }
            } else {
                errMsg := "HTTP " response.status
                try {
                    errData := JSON.Load(response.body)
                    if errData is Map && errData.Has("error")
                        errMsg := String(errData["error"])
                }
                return {success: false, text: "", error: errMsg}
            }
        } catch as e {
            return {success: false, text: "", error: "Whisper error: " e.Message}
        }
    }

    /**
     * Test connection to Whisper server
     */
    TestConnection() {
        if this.BaseUrl = ""
            return {available: false, error: "Server URL not configured"}

        try {
            ; Try to reach the server (GET /v1/models or just base URL)
            url := RTrim(this.BaseUrl, "/")
            headers := Map()
            if this.ApiKey != ""
                headers["Authorization"] := "Bearer " this.ApiKey

            response := HttpClient.Get(url "/v1/models", headers)

            if response.error != ""
                return {available: false, error: "Cannot reach server: " response.error}

            if response.status >= 200 && response.status < 500
                return {available: true, error: ""}

            return {available: false, error: "Server returned HTTP " response.status}
        } catch as e {
            return {available: false, error: e.Message}
        }
    }

    /**
     * Fetch available models from Whisper server
     * @returns {Object} {success: bool, models: Array, error: string}
     */
    GetModels() {
        if this.BaseUrl = ""
            return {success: false, models: [], error: "Server URL not configured"}

        try {
            url := RTrim(this.BaseUrl, "/") "/v1/models"
            headers := Map()
            if this.ApiKey != ""
                headers["Authorization"] := "Bearer " this.ApiKey

            response := HttpClient.Get(url, headers)

            if response.error != ""
                return {success: false, models: [], error: response.error}

            if response.status < 200 || response.status >= 300
                return {success: false, models: [], error: "HTTP " response.status}

            data := JSON.Load(response.body)
            models := []

            ; OpenAI format: {data: [{id: "model-name"}, ...]}
            if data is Map && data.Has("data") {
                for item in data["data"] {
                    if item is Map && item.Has("id")
                        models.Push(item["id"])
                    else if item.HasProp("id")
                        models.Push(item.id)
                }
            }

            return {success: true, models: models, error: ""}
        } catch as e {
            return {success: false, models: [], error: e.Message}
        }
    }
}
