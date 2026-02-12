#Requires AutoHotkey v2.0

/**
 * ModelsTab - STT engine configuration tab for Settings window
 */
class ModelsTab {
    static EngineDropdown := ""
    static WhisperUrlEdit := ""
    static WhisperModelDropdown := ""
    static WhisperKeyEdit := ""
    static WhisperControls := []
    static ConnectBtn := ""
    static ConnectStatus := ""

    /**
     * Build the Models tab content
     * @param gui Parent GUI
     * @param config ConfigManager instance
     */
    static Build(gui, config) {
        this.WhisperControls := []
        y := 40
        x := 20

        gui.SetFont("Bold")
        gui.Add("Text", "x" x " y" y, "Speech-to-Text Engine")
        gui.SetFont("Norm")
        y += 25

        gui.Add("Text", "x" x " y" y, "Engine:")
        this.EngineDropdown := gui.Add("DropDownList", "x" (x+80) " y" (y-3) " w260 vSTTEngine", ["Windows Speech Recognition (Free)", "Whisper Server"])
        currentEngine := config.Get("STT", "DefaultEngine", "windows")
        this.EngineDropdown.Choose(currentEngine = "whisper" ? 2 : 1)
        this.EngineDropdown.OnEvent("Change", (*) => this.OnEngineChange())
        y += 40

        ; Whisper server settings (shown/hidden based on selection)
        gui.SetFont("Bold")
        ctrl := gui.Add("Text", "x" x " y" y " vWhisperHeader", "Whisper Server Settings")
        this.WhisperControls.Push(ctrl)
        gui.SetFont("Norm")
        y += 25

        ctrl := gui.Add("Text", "x" x " y" y " vWhisperUrlLabel", "Server URL:")
        this.WhisperControls.Push(ctrl)
        this.WhisperUrlEdit := gui.Add("Edit", "x" (x+90) " y" (y-3) " w250 vWhisperUrl", config.Get("STT_Whisper", "BaseUrl", "http://localhost:8080"))
        this.WhisperControls.Push(this.WhisperUrlEdit)
        y += 30

        ctrl := gui.Add("Text", "x" x " y" y " vWhisperKeyLabel", "API Key:")
        this.WhisperControls.Push(ctrl)
        maskedKey := CredentialManager.GetMasked("stt_whisper")
        this.WhisperKeyEdit := gui.Add("Edit", "x" (x+90) " y" (y-3) " w250 vWhisperKey Password", maskedKey)
        this.WhisperControls.Push(this.WhisperKeyEdit)
        y += 28

        ctrl := gui.Add("Text", "x" (x+90) " y" y " w250 c666666 vWhisperKeyNote", "Required for OpenAI API. Optional for`nself-hosted servers.")
        this.WhisperControls.Push(ctrl)
        y += 35

        ; Connect button - tests connection and fetches models
        this.ConnectBtn := gui.Add("Button", "x" x " y" y " w180 h28 vWhisperConnectBtn", "Connect && Load Models")
        this.ConnectBtn.OnEvent("Click", (*) => this.OnConnect(config))
        this.WhisperControls.Push(this.ConnectBtn)

        this.ConnectStatus := gui.Add("Text", "x" (x+190) " y" (y+5) " w200 c666666 vWhisperConnectStatus", "")
        this.WhisperControls.Push(this.ConnectStatus)
        y += 40

        ; Model dropdown (populated on connect)
        ctrl := gui.Add("Text", "x" x " y" y " vWhisperModelLabel", "Model:")
        this.WhisperControls.Push(ctrl)
        this.WhisperModelDropdown := gui.Add("DropDownList", "x" (x+90) " y" (y-3) " w250 vWhisperModel")
        this.WhisperControls.Push(this.WhisperModelDropdown)

        ; Pre-populate with saved model if any
        savedModel := config.Get("STT_Whisper", "Model", "whisper-1")
        if savedModel != "" {
            this.WhisperModelDropdown.Add([savedModel])
            this.WhisperModelDropdown.Choose(1)
        }
        y += 35

        ; Info text
        gui.Add("Text", "x" x " y" y " w400 c666666", "Windows Speech Recognition is built-in and free, but accuracy is limited.`nFor better results, use a Whisper server (e.g., faster-whisper-server).`nClick 'Connect' to load available models from the server.")

        ; Show/hide Whisper controls based on current selection
        this.OnEngineChange()
    }

    /**
     * Handle engine dropdown change
     */
    static OnEngineChange() {
        isWhisper := this.EngineDropdown.Value = 2
        for ctrl in this.WhisperControls {
            ctrl.Visible := isWhisper
        }
    }

    /**
     * Connect to Whisper server and fetch models
     */
    static OnConnect(config) {
        this.ConnectStatus.Value := "Connecting..."
        this.ConnectStatus.SetFont("c666666")
        this.ConnectBtn.Enabled := false

        SetTimer(() => this.DoConnect(config), -1)
    }

    /**
     * Perform connection + model fetch (async)
     */
    static DoConnect(config) {
        baseUrl := this.WhisperUrlEdit.Value
        apiKey := this.WhisperKeyEdit.Value

        ; Don't use masked key for testing
        if apiKey = CredentialManager.GetMasked("stt_whisper")
            apiKey := CredentialManager.Retrieve("stt_whisper")

        provider := STTWhisper(baseUrl, "", apiKey)

        ; Test connection first
        result := provider.TestConnection()
        if !result.available {
            this.ConnectStatus.Value := "Failed: " SubStr(result.error, 1, 40)
            this.ConnectStatus.SetFont("cCC0000")
            this.ConnectBtn.Enabled := true
            return
        }

        ; Fetch models
        modelResult := provider.GetModels()
        if modelResult.success && modelResult.models.Length > 0 {
            ; Clear and repopulate model dropdown
            this.WhisperModelDropdown.Delete()
            this.WhisperModelDropdown.Add(modelResult.models)

            ; Select previously saved model if it exists in the list
            savedModel := config.Get("STT_Whisper", "Model", "whisper-1")
            selected := false
            for i, name in modelResult.models {
                if name = savedModel {
                    this.WhisperModelDropdown.Choose(i)
                    selected := true
                    break
                }
            }
            if !selected
                this.WhisperModelDropdown.Choose(1)

            this.ConnectStatus.Value := "Connected - " modelResult.models.Length " model(s)"
            this.ConnectStatus.SetFont("c00AA00")
        } else {
            ; Connected but couldn't fetch models - keep manual entry available
            this.ConnectStatus.Value := "Connected (models not listed)"
            this.ConnectStatus.SetFont("c00AA00")
        }

        this.ConnectBtn.Enabled := true
    }

    /**
     * Save Models tab settings
     */
    static SaveAll(config) {
        ; Save engine selection
        engine := this.EngineDropdown.Value = 2 ? "whisper" : "windows"
        config.Set("STT", "DefaultEngine", engine)

        ; Save Whisper settings
        config.Set("STT_Whisper", "BaseUrl", this.WhisperUrlEdit.Value)

        ; Save selected model from dropdown
        if this.WhisperModelDropdown.Text != ""
            config.Set("STT_Whisper", "Model", this.WhisperModelDropdown.Text)

        ; Save API key if changed (not masked placeholder)
        newKey := this.WhisperKeyEdit.Value
        maskedKey := CredentialManager.GetMasked("stt_whisper")
        if newKey != maskedKey && newKey != ""
            CredentialManager.Store("stt_whisper", newKey)
        else if newKey = ""
            CredentialManager.Delete("stt_whisper")
    }
}
