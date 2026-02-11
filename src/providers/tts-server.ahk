#Requires AutoHotkey v2.0

/**
 * TTSServer - Server-based Text-to-Speech
 *
 * Sends text to a TTS server, receives audio, plays via mciSendString.
 * API: POST /v1/audio/speech with JSON body {input, voice, model}
 */
class TTSServer extends TTSBase {
    Name := "Server TTS"
    BaseUrl := ""
    Voice := ""
    Model := ""
    ApiKey := ""
    Speed := 1.0
    IsSpeaking := false
    IsPaused := false
    CurrentPlaybackFile := ""
    Player := ""

    __New(baseUrl := "", voice := "", model := "", apiKey := "", speed := 1.0) {
        this.BaseUrl := baseUrl
        this.Voice := voice
        this.Model := model
        this.ApiKey := apiKey
        this.Speed := speed
    }

    /**
     * Speak text via server TTS
     * @param text Text to speak
     * @returns {Object} {success: bool, error: string}
     */
    Speak(text) {
        if this.BaseUrl = ""
            return {success: false, error: "TTS server URL not configured"}

        if text = ""
            return {success: false, error: "No text to speak"}

        try {
            ; Stop any current playback
            if this.IsSpeaking
                this.Stop()

            ; Request audio from server
            url := RTrim(this.BaseUrl, "/") "/v1/audio/speech"

            body := Map()
            body["input"] := text
            if this.Voice != ""
                body["voice"] := this.Voice
            body["model"] := this.Model != "" ? this.Model : "tts-1"
            body["response_format"] := "wav"
            if this.Speed != 1.0
                body["speed"] := this.Speed

            headers := Map()
            headers["Content-Type"] := "application/json"
            if this.ApiKey != ""
                headers["Authorization"] := "Bearer " this.ApiKey

            ; Make request - expect binary audio response
            whr := ComObject("WinHttp.WinHttpRequest.5.1")
            whr.SetTimeouts(30000, 30000, 30000, 60000)
            whr.Open("POST", url, false)
            for name, value in headers
                whr.SetRequestHeader(name, value)
            whr.Send(JSON.Dump(body))

            if whr.Status != 200
                return {success: false, error: "Server returned HTTP " whr.Status}

            ; Save audio to temp file
            tempDir := A_Temp "\TerminalTalk"
            if !DirExist(tempDir)
                DirCreate(tempDir)
            ; Detect format from Content-Type header
            contentType := ""
            try contentType := whr.GetResponseHeader("Content-Type")
            ext := ".wav"
            if InStr(contentType, "mp3") || InStr(contentType, "mpeg")
                ext := ".mp3"
            else if InStr(contentType, "ogg")
                ext := ".ogg"
            else if InStr(contentType, "flac")
                ext := ".flac"

            this.CurrentPlaybackFile := tempDir "\tts_playback_" A_TickCount ext

            ; Save binary response
            stream := ComObject("ADODB.Stream")
            stream.Type := 1  ; adTypeBinary
            stream.Open()
            stream.Write(whr.ResponseBody)
            stream.SaveToFile(this.CurrentPlaybackFile, 2)
            stream.Close()

            ; Play audio via Windows Media Player (handles MP3, WAV, OGG, etc.)
            this.Player := ComObject("WMPlayer.OCX")
            this.Player.URL := this.CurrentPlaybackFile
            this.Player.controls.play()

            this.IsSpeaking := true
            this.IsPaused := false
            return {success: true, error: ""}
        } catch as e {
            return {success: false, error: "Server TTS error: " e.Message}
        }
    }

    /**
     * Pause playback
     */
    Pause() {
        if !this.IsSpeaking || this.IsPaused
            return
        try {
            this.Player.controls.pause()
            this.IsPaused := true
        }
    }

    /**
     * Resume playback
     */
    Resume() {
        if !this.IsPaused
            return
        try {
            this.Player.controls.play()
            this.IsPaused := false
        }
    }

    /**
     * Stop playback
     */
    Stop() {
        try this.Player.controls.stop()
        this.Player := ""
        this.IsSpeaking := false
        this.IsPaused := false

        ; Clean up temp file
        if this.CurrentPlaybackFile != "" && FileExist(this.CurrentPlaybackFile) {
            try FileDelete(this.CurrentPlaybackFile)
            this.CurrentPlaybackFile := ""
        }
    }

    /**
     * Check if playback has finished
     */
    IsFinished() {
        if !this.IsSpeaking
            return true
        try {
            ; WMPlayer playState: 1=stopped, 2=paused, 3=playing
            if this.Player.playState = 1 {
                this.IsSpeaking := false
                this.IsPaused := false
                this.Player := ""
                if this.CurrentPlaybackFile != "" && FileExist(this.CurrentPlaybackFile) {
                    try FileDelete(this.CurrentPlaybackFile)
                    this.CurrentPlaybackFile := ""
                }
                return true
            }
            return false
        } catch {
            this.IsSpeaking := false
            return true
        }
    }

    /**
     * Test connection to TTS server
     */
    TestConnection() {
        if this.BaseUrl = ""
            return {available: false, error: "Server URL not configured"}

        try {
            url := RTrim(this.BaseUrl, "/")
            headers := Map()
            if this.ApiKey != ""
                headers["Authorization"] := "Bearer " this.ApiKey

            response := HttpClient.Get(url, headers)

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
     * Fetch available voices from TTS server
     * Tries common endpoints: /v1/voices, /v1/audio/voices, /voices
     * @returns {Object} {success: bool, voices: Array, error: string}
     */
    static FetchVoices(baseUrl, apiKey := "") {
        if baseUrl = ""
            return {success: false, voices: [], error: "Server URL not configured"}

        url := RTrim(baseUrl, "/")
        headers := Map()
        if apiKey != ""
            headers["Authorization"] := "Bearer " apiKey

        ; Try common voice listing endpoints
        endpoints := ["/v1/voices", "/v1/audio/voices", "/voices"]

        for endpoint in endpoints {
            try {
                response := HttpClient.Get(url endpoint, headers)
                if response.error != "" || response.status < 200 || response.status >= 300
                    continue

                data := JSON.Load(response.body)
                voices := []

                ; Format: {voices: [{name: "..."}, ...]} or {voices: ["name", ...]}
                voiceList := ""
                if data is Map {
                    if data.Has("voices")
                        voiceList := data["voices"]
                    else if data.Has("data")
                        voiceList := data["data"]
                }

                if voiceList != "" {
                    for item in voiceList {
                        if item is Map {
                            if item.Has("name")
                                voices.Push(item["name"])
                            else if item.Has("voice_id")
                                voices.Push(item["voice_id"])
                            else if item.Has("id")
                                voices.Push(item["id"])
                        } else if IsObject(item) {
                            if item.HasProp("name")
                                voices.Push(item.name)
                            else if item.HasProp("voice_id")
                                voices.Push(item.voice_id)
                            else if item.HasProp("id")
                                voices.Push(item.id)
                        } else {
                            voices.Push(String(item))
                        }
                    }
                }

                if voices.Length > 0
                    return {success: true, voices: voices, error: ""}
            }
        }

        return {success: false, voices: [], error: "No voice list endpoint found"}
    }
}
