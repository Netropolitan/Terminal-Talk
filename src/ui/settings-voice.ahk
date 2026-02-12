#Requires AutoHotkey v2.0

/**
 * VoiceTab - TTS settings tab for Settings window
 */
class VoiceTab {
    static VoiceDropdown := ""
    static RateSlider := ""
    static RateValue := ""
    static VolumeSlider := ""
    static VolumeValue := ""
    static TestBtn := ""
    static EngineDropdown := ""
    static ServerControls := []
    static ServerUrlEdit := ""
    static ServerVoiceDropdown := ""
    static ServerConnectBtn := ""
    static ServerConnectStatus := ""
    static ServerTestBtn := ""
    static ServerSpeedSlider := ""
    static ServerSpeedValue := ""
    static TestServerInstance := ""
    static TestSAPIInstance := ""

    /**
     * Build the TTS tab content
     */
    static Build(gui, config) {
        this.ServerControls := []
        y := 40
        x := 20

        ; TTS Engine selection
        gui.SetFont("Bold")
        gui.Add("Text", "x" x " y" y, "Text-to-Speech Engine")
        gui.SetFont("Norm")
        y += 25

        gui.Add("Text", "x" x " y" y, "Engine:")
        this.EngineDropdown := gui.Add("DropDownList", "x" (x+80) " y" (y-3) " w260 vTTSEngine", ["Windows SAPI (Free)", "TTS Server"])
        currentEngine := config.Get("TTS", "DefaultEngine", "windows")
        this.EngineDropdown.Choose(currentEngine = "server" ? 2 : 1)
        this.EngineDropdown.OnEvent("Change", (*) => this.OnEngineChange())
        y += 35

        ; Windows SAPI Settings
        gui.SetFont("Bold")
        gui.Add("Text", "x" x " y" y, "Windows Voice Settings")
        gui.SetFont("Norm")
        y += 25

        ; Voice selection
        gui.Add("Text", "x" x " y" y, "Voice:")
        this.VoiceDropdown := gui.Add("DropDownList", "x" (x+80) " y" (y-3) " w300 vTTSVoice")

        ; Populate voices
        try {
            tempVoice := ComObject("SAPI.SpVoice")
            voices := tempVoice.GetVoices()
            voiceNames := []
            Loop voices.Count {
                voiceNames.Push(voices.Item(A_Index - 1).GetDescription())
            }
            this.VoiceDropdown.Add(voiceNames)

            ; Select current voice
            currentVoice := config.Get("TTS_Windows", "Voice", "")
            if currentVoice != "" {
                for i, name in voiceNames {
                    if name = currentVoice {
                        this.VoiceDropdown.Choose(i)
                        break
                    }
                }
            }
            if this.VoiceDropdown.Value = 0 && voiceNames.Length > 0
                this.VoiceDropdown.Choose(1)
        }
        y += 30

        ; Rate slider (-10 to 10)
        gui.Add("Text", "x" x " y" y, "Speed:")
        this.RateSlider := gui.Add("Slider", "x" (x+80) " y" (y-3) " w220 Range-10-10 TickInterval1 vTTSRate AltSubmit")
        this.RateSlider.Value := Integer(config.Get("TTS_Windows", "Rate", "0"))
        this.RateSlider.OnEvent("Change", (*) => this.OnRateChange())
        this.RateValue := gui.Add("Text", "x" (x+310) " y" y " w40", String(this.RateSlider.Value))
        y += 35

        ; Volume slider (0 to 100)
        gui.Add("Text", "x" x " y" y, "Volume:")
        this.VolumeSlider := gui.Add("Slider", "x" (x+80) " y" (y-3) " w220 Range0-100 TickInterval10 vTTSVolume AltSubmit")
        this.VolumeSlider.Value := Integer(config.Get("TTS_Windows", "Volume", "100"))
        this.VolumeSlider.OnEvent("Change", (*) => this.OnVolumeChange())
        this.VolumeValue := gui.Add("Text", "x" (x+310) " y" y " w40", String(this.VolumeSlider.Value))
        y += 35

        ; Test button
        this.TestBtn := gui.Add("Button", "x" x " y" y " w100 h28", "Test Voice")
        this.TestBtn.OnEvent("Click", (*) => this.OnTestVoice())
        y += 40

        ; Server TTS settings
        gui.SetFont("Bold")
        ctrl := gui.Add("Text", "x" x " y" y " vServerHeader", "TTS Server Settings")
        this.ServerControls.Push(ctrl)
        gui.SetFont("Norm")
        y += 25

        ctrl := gui.Add("Text", "x" x " y" y " vServerUrlLabel", "Server URL:")
        this.ServerControls.Push(ctrl)
        this.ServerUrlEdit := gui.Add("Edit", "x" (x+90) " y" (y-3) " w250 vServerTTSUrl", config.Get("TTS_Server", "BaseUrl", ""))
        this.ServerControls.Push(this.ServerUrlEdit)
        y += 30

        ; Voice dropdown + Test Voice on same row
        ctrl := gui.Add("Text", "x" x " y" y " vServerVoiceLabel", "Voice:")
        this.ServerControls.Push(ctrl)
        this.ServerVoiceDropdown := gui.Add("DropDownList", "x" (x+90) " y" (y-3) " w250 vServerTTSVoice")
        this.ServerControls.Push(this.ServerVoiceDropdown)

        this.ServerTestBtn := gui.Add("Button", "x" (x+350) " y" (y-4) " w100 h26 vServerTestBtn", "Test Voice")
        this.ServerTestBtn.OnEvent("Click", (*) => this.OnTestServerVoice())
        this.ServerControls.Push(this.ServerTestBtn)

        ; Pre-populate with saved voice if any
        savedVoice := config.Get("TTS_Server", "Voice", "")
        if savedVoice != "" {
            this.ServerVoiceDropdown.Add([savedVoice])
            this.ServerVoiceDropdown.Choose(1)
        }
        y += 30

        ; Speed slider (0.25 to 4.0, displayed as percentage-like)
        ctrl := gui.Add("Text", "x" x " y" y " vServerSpeedLabel", "Speed:")
        this.ServerControls.Push(ctrl)
        this.ServerSpeedSlider := gui.Add("Slider", "x" (x+90) " y" (y-3) " w220 Range25-400 TickInterval25 vServerTTSSpeed AltSubmit")
        savedSpeed := config.Get("TTS_Server", "Speed", "100")
        this.ServerSpeedSlider.Value := Integer(savedSpeed)
        this.ServerSpeedSlider.OnEvent("Change", (*) => this.OnServerSpeedChange())
        this.ServerControls.Push(this.ServerSpeedSlider)

        this.ServerSpeedValue := gui.Add("Text", "x" (x+320) " y" y " w50 vServerSpeedVal", this.FormatSpeed(this.ServerSpeedSlider.Value))
        this.ServerControls.Push(this.ServerSpeedValue)
        y += 35

        ; Connect button + status below
        this.ServerConnectBtn := gui.Add("Button", "x" x " y" y " w150 h28 vServerConnectBtn", "Connect && Load Voices")
        this.ServerConnectBtn.OnEvent("Click", (*) => this.OnServerConnect(config))
        this.ServerControls.Push(this.ServerConnectBtn)

        this.ServerConnectStatus := gui.Add("Text", "x" (x+160) " y" (y+5) " w200 c666666 vServerConnectStatus", "")
        this.ServerControls.Push(this.ServerConnectStatus)

        ; Show/hide based on engine
        this.OnEngineChange()
    }

    static OnEngineChange() {
        isServer := this.EngineDropdown.Value = 2
        for ctrl in this.ServerControls
            ctrl.Visible := isServer
    }

    static OnServerSpeedChange() {
        this.ServerSpeedValue.Value := this.FormatSpeed(this.ServerSpeedSlider.Value)
    }

    static FormatSpeed(val) {
        ; Slider is 25-400 representing 0.25x to 4.0x
        return Format("{:.2f}x", val / 100)
    }

    /**
     * Test TTS server voice
     */
    static OnTestServerVoice() {
        voice := this.ServerVoiceDropdown.Text
        if !voice || voice = "(Connect to load)" {
            MsgBox("Select a voice first. Click 'Connect & Load Voices' to fetch voices from the server.", "Terminal Talk", "Iconi")
            return
        }

        baseUrl := this.ServerUrlEdit.Value
        if !baseUrl {
            MsgBox("Enter a server URL first.", "Terminal Talk", "Iconi")
            return
        }

        ; Stop any previous test playback
        if this.TestServerInstance
            this.TestServerInstance.Stop()

        speed := this.ServerSpeedSlider.Value / 100
        this.TestServerInstance := TTSServer(baseUrl, voice, "", "", speed)
        result := this.TestServerInstance.Speak("Hi, thank you for selecting my voice.")

        if !result.success
            MsgBox("Voice test failed: " result.error, "Terminal Talk", "IconX")
    }

    static OnRateChange() {
        this.RateValue.Value := String(this.RateSlider.Value)
    }

    static OnVolumeChange() {
        this.VolumeValue.Value := String(this.VolumeSlider.Value)
    }

    /**
     * Test voice with sample text
     */
    static OnTestVoice() {
        try {
            spVoice := ComObject("SAPI.SpVoice")

            ; Set selected voice
            if this.VoiceDropdown.Value > 0 {
                voices := spVoice.GetVoices()
                if this.VoiceDropdown.Value <= voices.Count
                    spVoice.Voice := voices.Item(this.VoiceDropdown.Value - 1)
            }

            spVoice.Rate := this.RateSlider.Value
            spVoice.Volume := this.VolumeSlider.Value

            ; Store in static so COM object isn't garbage collected before async playback finishes
            this.TestSAPIInstance := spVoice

            ; Speak test text asynchronously
            spVoice.Speak("Terminal Talk is ready. This is a voice test.", 1)
        } catch as e {
            MsgBox("Voice test failed: " e.Message, "Terminal Talk", "IconX")
        }
    }

    /**
     * Connect to TTS server and fetch voices
     */
    static OnServerConnect(config) {
        this.ServerConnectStatus.Value := "Connecting..."
        this.ServerConnectStatus.SetFont("c666666")
        this.ServerConnectBtn.Enabled := false

        SetTimer(() => this.DoServerConnect(config), -1)
    }

    /**
     * Perform TTS server connection + voice fetch (async)
     */
    static DoServerConnect(config) {
        baseUrl := this.ServerUrlEdit.Value

        ; Test connection first
        server := TTSServer(baseUrl)
        result := server.TestConnection()

        if !result.available {
            this.ServerConnectStatus.Value := "Failed: " SubStr(result.error, 1, 40)
            this.ServerConnectStatus.SetFont("cCC0000")
            this.ServerConnectBtn.Enabled := true
            return
        }

        ; Fetch voices
        voiceResult := TTSServer.FetchVoices(baseUrl)
        if voiceResult.success && voiceResult.voices.Length > 0 {
            ; Clear and repopulate voice dropdown
            this.ServerVoiceDropdown.Delete()
            this.ServerVoiceDropdown.Add(voiceResult.voices)

            ; Select previously saved voice if it exists
            savedVoice := config.Get("TTS_Server", "Voice", "")
            selected := false
            for i, name in voiceResult.voices {
                if name = savedVoice {
                    this.ServerVoiceDropdown.Choose(i)
                    selected := true
                    break
                }
            }
            if !selected
                this.ServerVoiceDropdown.Choose(1)

            this.ServerConnectStatus.Value := "Connected - " voiceResult.voices.Length " voice(s)"
            this.ServerConnectStatus.SetFont("c00AA00")
        } else {
            this.ServerConnectStatus.Value := "Connected (no voices listed)"
            this.ServerConnectStatus.SetFont("c00AA00")
        }

        this.ServerConnectBtn.Enabled := true
    }

    /**
     * Save TTS tab settings
     */
    static SaveAll(config) {
        ; Save TTS engine
        engine := this.EngineDropdown.Value = 2 ? "server" : "windows"
        config.Set("TTS", "DefaultEngine", engine)

        ; Save Windows voice settings
        if this.VoiceDropdown.Text != ""
            config.Set("TTS_Windows", "Voice", this.VoiceDropdown.Text)
        config.Set("TTS_Windows", "Rate", String(this.RateSlider.Value))
        config.Set("TTS_Windows", "Volume", String(this.VolumeSlider.Value))

        ; Save server settings
        config.Set("TTS_Server", "BaseUrl", this.ServerUrlEdit.Value)
        if this.ServerVoiceDropdown.Text != ""
            config.Set("TTS_Server", "Voice", this.ServerVoiceDropdown.Text)
        config.Set("TTS_Server", "Speed", String(this.ServerSpeedSlider.Value))
    }
}
