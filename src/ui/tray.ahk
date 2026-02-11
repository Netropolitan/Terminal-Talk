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
        A_TrayMenu.Add("Settings", (*) => this.OnSettings())
        A_TrayMenu.Add()
        A_TrayMenu.Add("Exit", (*) => ExitApp())
        A_TrayMenu.Default := "Settings"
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
    }

    /**
     * Restore tray icon to default state
     */
    static SetDefault() {
        if FileExist(this.DefaultIcon) {
            TraySetIcon(this.DefaultIcon)
            A_IconTip := "Terminal Talk"
        }
    }

    static OnSettings() {
        SettingsWindow.Show()
    }
}
