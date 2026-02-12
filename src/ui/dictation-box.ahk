#Requires AutoHotkey v2.0

/**
 * DictationBox - Review STT window
 *
 * Centered window with Record/Stop toggle, editable transcription text,
 * Insert (paste at cursor) and Copy to Clipboard buttons.
 */
class DictationBox {
    static Gui := ""
    static RecordBtn := ""
    static StatusText := ""
    static EditCtrl := ""
    static InsertBtn := ""
    static CopyBtn := ""
    static Config := ""
    static STTProvider := ""
    static IsRecording := false

    /**
     * Show dictation box
     * @param config ConfigManager instance
     * @param sttProvider STT provider instance
     */
    static Show(config, sttProvider) {
        if this.Gui {
            WinActivate(this.Gui)
            return
        }

        this.Config := config
        this.STTProvider := sttProvider

        ; DPI awareness
        DllCall("SetThreadDpiAwarenessContext", "ptr", -4, "ptr")

        ; Create window
        this.Gui := Gui("+AlwaysOnTop -MaximizeBox", "Terminal Talk - Dictation")
        this.Gui.SetFont("s10", "Segoe UI")
        this.Gui.BackColor := "FFFFFF"

        y := 15

        ; Status text
        this.StatusText := this.Gui.Add("Text", "x15 y" y " w370 h20 c666666", "Ready - Click Record to start")
        y += 30

        ; Record/Stop button
        this.RecordBtn := this.Gui.Add("Button", "x15 y" y " w120 h32", "Record")
        this.RecordBtn.OnEvent("Click", (*) => this.OnRecordStop())

        ; Clear button
        clearBtn := this.Gui.Add("Button", "x145 y" y " w80 h32", "Clear")
        clearBtn.OnEvent("Click", (*) => this.OnClear())
        y += 45

        ; Editable text area
        this.EditCtrl := this.Gui.Add("Edit", "x15 y" y " w370 h180 Multi WantReturn")
        y += 195

        ; Action buttons
        this.InsertBtn := this.Gui.Add("Button", "x15 y" y " w120 h32", "Insert at Cursor")
        this.InsertBtn.OnEvent("Click", (*) => this.OnInsert())

        this.CopyBtn := this.Gui.Add("Button", "x145 y" y " w120 h32", "Copy to Clipboard")
        this.CopyBtn.OnEvent("Click", (*) => this.OnCopy())

        closeBtn := this.Gui.Add("Button", "x275 y" y " w110 h32", "Close")
        closeBtn.OnEvent("Click", (*) => this.Close())

        ; Event handlers
        this.Gui.OnEvent("Close", (*) => this.Close())
        this.Gui.OnEvent("Escape", (*) => this.Close())

        ; Show centered
        this.Gui.Show("w400 h" (y + 50))
    }

    /**
     * Handle Record/Stop button click
     */
    static OnRecordStop() {
        if this.IsRecording {
            this.StopRecording()
        } else {
            this.StartRecording()
        }
    }

    /**
     * Start recording
     */
    static StartRecording() {
        if !AudioRecorder.HasMicrophone() {
            this.StatusText.Value := "Error: No microphone detected"
            return
        }

        result := AudioRecorder.StartRecording()
        if !result.success {
            this.StatusText.Value := "Error: " result.error
            return
        }

        this.IsRecording := true
        this.RecordBtn.Text := "Stop"
        this.StatusText.Value := "Recording..."
        this.InsertBtn.Enabled := false
        this.CopyBtn.Enabled := false
        if this.Config.Get("General", "ShowNotifications", "1") = "1"
            TrayTip("Recording...", "Terminal Talk", 1)
        TrayManager.SetRecording()
    }

    /**
     * Stop recording and transcribe
     */
    static StopRecording() {
        if !this.IsRecording
            return

        recResult := AudioRecorder.StopRecording()
        this.IsRecording := false
        this.RecordBtn.Text := "Record"
        TrayManager.SetDefault()

        if !recResult.success {
            if recResult.error = "too_short"
                this.StatusText.Value := "Recording too short - try again"
            else
                this.StatusText.Value := "Error: " recResult.error
            this.InsertBtn.Enabled := true
            this.CopyBtn.Enabled := true
            return
        }

        ; Transcribe
        this.StatusText.Value := "Transcribing..."
        this.RecordBtn.Enabled := false

        ; Run transcription async
        SetTimer(() => this.DoTranscribe(recResult.filePath), -1)
    }

    /**
     * Perform transcription (async via timer)
     */
    static DoTranscribe(filePath) {
        language := this.Config.Get("General", "Language", "en-US")
        result := this.STTProvider.Transcribe(filePath, language)

        ; Clean up temp file
        try FileDelete(filePath)

        if !this.Gui  ; Window was closed during transcription
            return

        this.RecordBtn.Enabled := true
        this.InsertBtn.Enabled := true
        this.CopyBtn.Enabled := true

        if !result.success {
            this.StatusText.Value := result.error
            return
        }

        ; Append transcribed text (allow multiple recordings)
        currentText := this.EditCtrl.Value
        if currentText != ""
            this.EditCtrl.Value := currentText " " result.text
        else
            this.EditCtrl.Value := result.text

        this.StatusText.Value := "Transcription complete - Edit text or record more"
    }

    /**
     * Insert text at original cursor position
     */
    static OnInsert() {
        text := this.EditCtrl.Value
        if text = "" {
            this.StatusText.Value := "Nothing to insert"
            return
        }

        ; Close the box first so focus returns to original app
        this.Gui.Hide()
        Sleep(200)

        ; Paste at cursor
        TextSelection.ReplaceSelectedText(text)

        ; Fully close
        this.Close()
    }

    /**
     * Copy text to clipboard
     */
    static OnCopy() {
        text := this.EditCtrl.Value
        if text = "" {
            this.StatusText.Value := "Nothing to copy"
            return
        }

        result := TextSelection.CopyToClipboard(text)
        if result.success
            this.StatusText.Value := "Copied to clipboard"
        else
            this.StatusText.Value := "Copy failed: " result.error
    }

    /**
     * Clear the text area
     */
    static OnClear() {
        this.EditCtrl.Value := ""
        this.StatusText.Value := "Ready - Click Record to start"
    }

    /**
     * Close dictation box
     */
    static Close() {
        ; Cancel any active recording
        if this.IsRecording {
            AudioRecorder.CancelRecording()
            this.IsRecording := false
        }

        if this.Gui {
            this.Gui.Destroy()
            this.Gui := ""
        }
    }
}
