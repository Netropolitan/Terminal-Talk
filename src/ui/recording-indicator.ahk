#Requires AutoHotkey v2.0

/**
 * RecordingIndicator - Small red dot overlay shown during recording
 *
 * Positioned at bottom-right of screen, shows recording status with elapsed time.
 */
class RecordingIndicator {
    static Gui := ""
    static TimeText := ""
    static UpdateTimer := 0

    /**
     * Show recording indicator
     */
    static Show() {
        if this.Gui
            return

        ; DPI awareness
        DllCall("SetThreadDpiAwarenessContext", "ptr", -4, "ptr")

        ; Create small overlay window
        this.Gui := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x20")
        this.Gui.BackColor := "1A1A1A"
        this.Gui.MarginX := 10
        this.Gui.MarginY := 6

        ; Make semi-transparent
        WinSetTransparent(220, this.Gui)

        ; Red dot indicator (using a red text circle)
        this.Gui.SetFont("s12 cFF3333", "Segoe UI")
        this.Gui.Add("Text", "x10 y8", Chr(0x2B24))  ; Filled circle ⬤

        ; "Recording" label
        this.Gui.SetFont("s10 cFFFFFF", "Segoe UI")
        this.Gui.Add("Text", "x30 y9", "Recording")

        ; Elapsed time
        this.Gui.SetFont("s9 cAAAAAA", "Segoe UI")
        this.TimeText := this.Gui.Add("Text", "x120 y10 w50", "0:00")

        ; Position bottom-right of screen
        monWidth := SysGet(78)   ; SM_CXVIRTUALSCREEN
        monHeight := SysGet(79)  ; SM_CYVIRTUALSCREEN

        guiW := 180
        guiH := 36
        xPos := monWidth - guiW - 20
        yPos := monHeight - guiH - 60

        this.Gui.Show("x" xPos " y" yPos " w" guiW " h" guiH " NoActivate")

        ; Start time update timer
        this.UpdateTimer := SetTimer(() => this.UpdateTime(), 1000)
    }

    /**
     * Hide recording indicator
     */
    static Hide() {
        if this.UpdateTimer
            SetTimer(this.UpdateTimer, 0)

        if this.Gui {
            this.Gui.Destroy()
            this.Gui := ""
            this.TimeText := ""
        }
    }

    /**
     * Update elapsed time display
     */
    static UpdateTime() {
        if !this.Gui || !this.TimeText
            return

        elapsedMs := AudioRecorder.GetElapsedMs()
        totalSec := elapsedMs // 1000
        mins := totalSec // 60
        secs := Mod(totalSec, 60)

        this.TimeText.Value := mins ":" Format("{:02}", secs)
    }
}
