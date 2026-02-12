/**
 * TrayManager - System tray integration for Terminal Talk
 */
class TrayManager {
    static DefaultIcon := ""
    static RecordingIcon := ""

    static Initialize() {
        ; Resolve icon paths (handle both compiled and source layouts)
        if A_IsCompiled {
            this.DefaultIcon := A_ScriptDir "\assets\icon.ico"
            this.RecordingIcon := A_ScriptDir "\assets\recording.ico"
        } else {
            this.DefaultIcon := A_ScriptDir "\..\assets\icon.ico"
            this.RecordingIcon := A_ScriptDir "\..\assets\recording.ico"
        }

        if FileExist(this.DefaultIcon)
            TraySetIcon(this.DefaultIcon)

        A_TrayMenu.Delete()
        A_TrayMenu.Add("Record", (*) => this.OnRecord())
        A_TrayMenu.Add()
        A_TrayMenu.Add("Settings", (*) => this.OnSettings())
        A_TrayMenu.Add()
        A_TrayMenu.Add("Exit", (*) => ExitApp())
        A_TrayMenu.Default := "Record"
        A_TrayMenu.ClickCount := 1
        A_IconTip := "Terminal Talk"
    }

    /**
     * Switch tray icon to recording state
     */
    static SetRecording() {
        if FileExist(this.RecordingIcon) {
            TraySetIcon(this.RecordingIcon)
            A_IconTip := "Terminal Talk - Recording..."
        }
        this.SetRecordingMenu()
    }

    /**
     * Restore tray icon to default state
     */
    static SetDefault() {
        if FileExist(this.DefaultIcon) {
            TraySetIcon(this.DefaultIcon)
            A_IconTip := "Terminal Talk"
        }
        this.SetDefaultMenu()
    }

    /**
     * Rename menu item to "Stop Recording" during recording
     */
    static SetRecordingMenu() {
        try A_TrayMenu.Rename("Record", "Stop Recording")
    }

    /**
     * Rename menu item back to "Record" when not recording
     */
    static SetDefaultMenu() {
        try A_TrayMenu.Rename("Stop Recording", "Record")
    }

    static OnRecord() {
        Orchestrator.OnTrayRecord()
    }

    static OnSettings() {
        SettingsWindow.Show()
    }
}
