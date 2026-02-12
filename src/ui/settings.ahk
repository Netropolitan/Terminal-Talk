/**
 * SettingsWindow - Main settings GUI for Terminal Talk
 *
 * Tabs: General, STT, TTS, Settings, About, Disclaimer
 */
class SettingsWindow {
    static Gui := ""
    static Tabs := ""
    static CurrentVersion := "1.1.4"
    static GitHubRepo := "https://github.com/Netropolitan/Terminal-Talk"

    static UpdateStatusText := ""
    static UpdateButton := ""
    static AboutUpdateStatusText := ""
    static AboutUpdateBtn := ""
    static UpdateAvailable := false
    static UpdateInstallerPath := ""
    static InputDeviceDropdown := ""
    static OutputDeviceDropdown := ""

    /**
     * Show settings window
     */
    static Show() {
        if this.Gui {
            WinActivate(this.Gui)
            return
        }

        DllCall("SetThreadDpiAwarenessContext", "ptr", -4, "ptr")
        ThemeManager.Load(AppConfig)

        this.Gui := Gui("+Resize -MaximizeBox", "Terminal Talk Settings")
        this.Gui.SetFont("s10", "Segoe UI")
        ThemeManager.Apply(this.Gui)

        this.Tabs := this.Gui.Add("Tab3", "w550 h450", ["General", "STT", "TTS", "Settings", "About", "Disclaimer"])

        ; General tab
        this.Tabs.UseTab("General")
        this.BuildGeneralTab()

        ; STT tab
        this.Tabs.UseTab("STT")
        ModelsTab.Build(this.Gui, AppConfig)

        ; TTS tab
        this.Tabs.UseTab("TTS")
        VoiceTab.Build(this.Gui, AppConfig)

        ; Settings tab
        this.Tabs.UseTab("Settings")
        this.BuildSettingsTab()

        ; About tab
        this.Tabs.UseTab("About")
        this.BuildAboutTab()

        ; Disclaimer tab
        this.Tabs.UseTab("Disclaimer")
        this.BuildDisclaimerTab()

        this.Tabs.UseTab()

        saveBtn := this.Gui.Add("Button", "x430 y460 w120", "Save Settings")
        saveBtn.OnEvent("Click", (*) => this.OnSave())

        this.Gui.OnEvent("Close", (*) => this.Close())
        this.Gui.OnEvent("Escape", (*) => this.Close())
        this.Gui.Show("w570 h500")
    }

    /**
     * Build General tab
     */
    static BuildGeneralTab() {
        y := 40

        this.Gui.Add("Text", "x20 y" y " +0x200", "Version")
        y += 25
        this.Gui.Add("Text", "x20 y" y, "v" this.CurrentVersion " - Terminal Talk")
        this.UpdateStatusText := this.Gui.Add("Text", "x200 y" y " w200 c666666", "")
        this.UpdateButton := this.Gui.Add("Button", "x400 y" (y-4) " w130 h24", "Check for Updates")
        this.UpdateButton.OnEvent("Click", (*) => this.OnCheckForUpdates())
        y += 30

        ; Hotkeys section
        this.Gui.SetFont("Bold")
        this.Gui.Add("Text", "x20 y" y, "Hotkeys")
        this.Gui.SetFont("Norm")
        y += 25

        this.Gui.Add("Text", "x20 y" y, "Quick STT:")
        quickKeyEdit := this.Gui.Add("Hotkey", "x150 y" (y-3) " w200 vQuickSTTKey")
        quickKeyEdit.Value := AppConfig.Get("Hotkeys", "QuickSTT", "^+b")
        this.Gui.Add("Text", "x360 y" y " c666666", "Hold whilst talking")
        y += 30

        this.Gui.Add("Text", "x20 y" y, "Review STT:")
        reviewKeyEdit := this.Gui.Add("Hotkey", "x150 y" (y-3) " w200 vReviewSTTKey")
        reviewKeyEdit.Value := AppConfig.Get("Hotkeys", "ReviewSTT", "^+n")
        this.Gui.Add("Text", "x360 y" y " c666666", "Opens dictation box")
        y += 30

        this.Gui.Add("Text", "x20 y" y, "Text-to-Speech:")
        ttsKeyEdit := this.Gui.Add("Hotkey", "x150 y" (y-3) " w200 vTTSKey")
        ttsKeyEdit.Value := AppConfig.Get("Hotkeys", "TTS", "^+m")
        this.Gui.Add("Text", "x360 y" y " c666666", "Reads selected text")
        y += 35

        ; Language
        this.Gui.Add("Text", "x20 y" y, "Language:")
        langDropdown := this.Gui.Add("DropDownList", "x150 y" (y-3) " w200 vLanguage", ["en-UK", "en-US"])
        currentLang := AppConfig.Get("General", "Language", "en-UK")
        langDropdown.Choose(currentLang = "en-US" ? 2 : 1)
        y += 35

        ; Startup options
        this.Gui.SetFont("Bold")
        this.Gui.Add("Text", "x20 y" y, "Startup")
        this.Gui.SetFont("Norm")
        y += 25

        startupCheck := this.Gui.Add("Checkbox", "x20 y" y " vRunOnStartup", "Run on Windows startup")
        if this.IsStartupEnabled()
            startupCheck.Value := 1
        y += 25

        trayCheck := this.Gui.Add("Checkbox", "x20 y" y " vStartMinimized", "Start minimized to system tray")
        if AppConfig.Get("General", "StartMinimized", "0") = "1"
            trayCheck.Value := 1
        y += 25

        notifyCheck := this.Gui.Add("Checkbox", "x20 y" y " vShowNotifications", "Show recording notifications")
        if AppConfig.Get("General", "ShowNotifications", "1") = "1"
            notifyCheck.Value := 1
        y += 30

        ; Analytics
        this.Gui.SetFont("Bold")
        this.Gui.Add("Text", "x20 y" y, "Updates && Analytics")
        this.Gui.SetFont("Norm")
        y += 25

        autoUpdateCheck := this.Gui.Add("Checkbox", "x20 y" y " vAutoCheckUpdates", "Automatically check for updates (monthly)")
        if AppConfig.Get("Updates", "AutoCheck", "1") = "1"
            autoUpdateCheck.Value := 1
        y += 25

        analyticsCheck := this.Gui.Add("Checkbox", "x20 y" y " vAnalyticsEnabled", "Help improve Terminal Talk (anonymous usage data)")
        if AppConfig.Get("Updates", "Analytics", "1") = "1"
            analyticsCheck.Value := 1
    }

    /**
     * Build Settings tab (audio devices + updates)
     */
    static BuildSettingsTab() {
        y := 40
        x := 20

        ; Audio Devices section
        this.Gui.SetFont("Bold s12")
        this.Gui.Add("Text", "x" x " y" y, "Audio Devices")
        this.Gui.SetFont("Norm s10")
        y += 30

        ; Input device (microphone)
        this.Gui.Add("Text", "x" x " y" y, "Microphone:")
        this.InputDeviceDropdown := this.Gui.Add("DropDownList", "x" (x+100) " y" (y-3) " w350 vInputDevice")
        inputDevices := AudioRecorder.GetInputDevices()
        deviceNames := ["System Default"]
        for dev in inputDevices
            deviceNames.Push(dev.name)
        this.InputDeviceDropdown.Add(deviceNames)

        ; Select saved device
        savedInput := AppConfig.Get("Audio", "InputDevice", "")
        selected := false
        if savedInput != "" {
            for i, name in deviceNames {
                if name = savedInput {
                    this.InputDeviceDropdown.Choose(i)
                    selected := true
                    break
                }
            }
        }
        if !selected
            this.InputDeviceDropdown.Choose(1)
        y += 35

        ; Output device (speakers)
        this.Gui.Add("Text", "x" x " y" y, "Speaker:")
        this.OutputDeviceDropdown := this.Gui.Add("DropDownList", "x" (x+100) " y" (y-3) " w350 vOutputDevice")
        outputNames := ["System Default"]

        ; Get SAPI outputs (most relevant for TTS)
        sapiOutputs := TTSWindows.GetSAPIOutputs()
        for name in sapiOutputs
            outputNames.Push(name)

        this.OutputDeviceDropdown.Add(outputNames)

        ; Select saved device
        savedOutput := AppConfig.Get("Audio", "OutputDevice", "")
        selected := false
        if savedOutput != "" {
            for i, name in outputNames {
                if name = savedOutput {
                    this.OutputDeviceDropdown.Choose(i)
                    selected := true
                    break
                }
            }
        }
        if !selected
            this.OutputDeviceDropdown.Choose(1)
    }

    /**
     * Build About tab
     */
    static BuildAboutTab() {
        y := 40
        x := 20

        this.Gui.SetFont("Bold s14")
        this.Gui.Add("Text", "x" x " y" y " w500", "Terminal Talk")
        this.Gui.SetFont("Norm s10")
        y += 25

        this.Gui.Add("Text", "x" x " y" y " w500 c666666", "Speech-to-Text and Text-to-Speech for Windows")
        y += 22

        this.Gui.SetFont("Bold")
        this.Gui.Add("Text", "x" x " y" y, "Version")
        this.Gui.SetFont("Norm")
        y += 22

        this.Gui.Add("Text", "x" x " y" y, "v" this.CurrentVersion)
        this.AboutUpdateBtn := this.Gui.Add("Button", "x" (x+80) " y" (y-4) " w120 h24", "Check for Updates")
        this.AboutUpdateBtn.OnEvent("Click", (*) => this.OnCheckForUpdates())
        uninstallBtn := this.Gui.Add("Button", "x" (x+210) " y" (y-4) " w80 h24", "Uninstall")
        uninstallBtn.OnEvent("Click", (*) => this.Uninstall())
        this.AboutUpdateStatusText := this.Gui.Add("Text", "x" (x+300) " y" y " w200 c666666", "")
        y += 28

        this.Gui.SetFont("Bold")
        this.Gui.Add("Text", "x" x " y" y, "Netropolitan Academy")
        this.Gui.SetFont("Norm")
        y += 22

        this.Gui.Add("Text", "x" x " y" y " c666666", "./run the revolution.")
        y += 20

        netroLink := this.Gui.Add("Text", "x" x " y" y " c0066CC", "netropolitan.xyz")
        netroLink.OnEvent("Click", (*) => Run("https://netropolitan.xyz/"))
        y += 25

        this.Gui.SetFont("Bold")
        this.Gui.Add("Text", "x" x " y" y, "Developer")
        this.Gui.SetFont("Norm")
        y += 22

        this.Gui.Add("Text", "x" x " y" y, "(c) 2026 Jamie Bykov-Brett")
        y += 20
        this.Gui.Add("Text", "x" x " y" y, "Bykov-Brett Enterprises")
        y += 20

        siteLink := this.Gui.Add("Text", "x" x " y" y " c0066CC", "bykovbrett.net")
        siteLink.OnEvent("Click", (*) => Run("https://bykovbrett.net/"))
        y += 20

        emailLink := this.Gui.Add("Text", "x" x " y" y " c0066CC", "jamie@bykovbrett.net")
        emailLink.OnEvent("Click", (*) => Run("mailto:jamie@bykovbrett.net"))
        y += 22

        this.Gui.SetFont("Bold")
        this.Gui.Add("Text", "x" x " y" y, "License")
        this.Gui.SetFont("Norm")
        y += 22
        this.Gui.Add("Text", "x" x " y" y " w500", "Licensed under CC BY-NC-ND (Creative Commons")
        y += 18
        this.Gui.Add("Text", "x" x " y" y " w500", "Attribution-NonCommercial-NoDerivatives).")
        y += 28

        coffeeBtn := this.Gui.Add("Button", "x" x " y" y " w140 h28", "Buy Me A Coffee")
        coffeeBtn.OnEvent("Click", (*) => Run("https://buymeacoffee.com/jamiebykovbrett"))

        shareBtn := this.Gui.Add("Button", "x" (x + 150) " y" y " w140 h28", "Share on GitHub")
        shareBtn.OnEvent("Click", (*) => Run(this.GitHubRepo))
    }

    /**
     * Build Disclaimer tab
     */
    static BuildDisclaimerTab() {
        y := 40
        x := 20

        this.Gui.SetFont("Bold s12")
        this.Gui.Add("Text", "x" x " y" y " w500", "Disclaimer")
        this.Gui.SetFont("Norm s10")
        y += 30

        disclaimerText := "
        (
TERMS OF USE AND DISCLAIMER

Last updated: February 2026

By using Terminal Talk ("the Software"), you agree to be bound by these terms. If you do not agree, do not use the Software.

1. SOFTWARE PROVIDED "AS IS"
THE SOFTWARE IS PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, AND NON-INFRINGEMENT. THE ENTIRE RISK AS TO THE QUALITY AND PERFORMANCE OF THE SOFTWARE IS WITH YOU.

2. LIMITATION OF LIABILITY
IN NO EVENT SHALL THE AUTHORS, DEVELOPERS, COPYRIGHT HOLDERS, OR BYKOV-BRETT ENTERPRISES BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES ARISING FROM USE OF THIS SOFTWARE.

3. AUDIO RECORDING AND SPEECH DATA
a) This software records audio from your microphone when you activate speech-to-text features
b) Audio recordings are temporary and automatically deleted after transcription
c) When using Windows Speech Recognition, audio is processed locally on your device
d) When using Whisper server, audio is sent to the configured server endpoint
e) You are responsible for ensuring appropriate consent when recording in shared spaces
f) Anonymous usage analytics may be collected (can be disabled in Settings)

4. SPEECH DATA PRIVACY
a) No audio data is stored permanently by this software
b) Server-based transcription sends audio data to your configured endpoint
c) Each speech service has their own privacy policy and terms
d) We do not store, access, or have visibility into your audio recordings

5. ACCEPTABLE USE
You agree NOT to use this Software to:
a) Record conversations without proper consent
b) Violate any applicable privacy or wiretapping laws
c) Process sensitive information through untrusted servers
d) Circumvent the terms of service of any speech service

6. INDEMNIFICATION
You agree to indemnify and hold harmless the developers, Bykov-Brett Enterprises, and their affiliates from any claims arising from your use of the Software.

7. GOVERNING LAW
These terms shall be governed by the laws of the United Kingdom.

(c) 2026 Bykov-Brett Enterprises. All rights reserved.
        )"

        this.Gui.Add("Edit", "x" x " y" y " w510 h340 ReadOnly Multi", disclaimerText)
    }

    /**
     * Check for updates
     */
    static OnCheckForUpdates() {
        ; Update UI on both tabs
        if this.UpdateStatusText
            this.UpdateStatusText.Value := "Checking..."
        if this.UpdateButton
            this.UpdateButton.Enabled := false
        if this.AboutUpdateStatusText
            this.AboutUpdateStatusText.Value := "Checking..."
        if this.AboutUpdateBtn
            this.AboutUpdateBtn.Enabled := false

        SetTimer(() => this.DoUpdateCheck(), -1)
    }

    static DoUpdateCheck() {
        result := UpdateManager.CheckForUpdates()

        if result.error != "" {
            if this.UpdateStatusText
                this.UpdateStatusText.Value := "Check failed"
            if this.UpdateButton
                this.UpdateButton.Enabled := true
            if this.AboutUpdateStatusText
                this.AboutUpdateStatusText.Value := "Check failed"
            if this.AboutUpdateBtn
                this.AboutUpdateBtn.Enabled := true
            return
        }

        if result.available {
            this.UpdateAvailable := true
            statusMsg := "Update available: v" result.version
            if this.UpdateStatusText {
                this.UpdateStatusText.Value := statusMsg
                this.UpdateStatusText.SetFont("cGreen")
            }
            if this.UpdateButton {
                this.UpdateButton.Text := "Download && Install"
                this.UpdateButton.OnEvent("Click", (*) => this.OnDownloadUpdate(), -1)
                this.UpdateButton.OnEvent("Click", (*) => this.OnDownloadUpdate())
            }
            if this.AboutUpdateStatusText {
                this.AboutUpdateStatusText.Value := statusMsg
                this.AboutUpdateStatusText.SetFont("cGreen")
            }
            if this.AboutUpdateBtn {
                this.AboutUpdateBtn.Text := "Download && Install"
                this.AboutUpdateBtn.OnEvent("Click", (*) => this.OnDownloadUpdate(), -1)
                this.AboutUpdateBtn.OnEvent("Click", (*) => this.OnDownloadUpdate())
            }
        } else {
            if this.UpdateStatusText {
                this.UpdateStatusText.Value := "Up to date"
                this.UpdateStatusText.SetFont("c666666")
            }
            if this.AboutUpdateStatusText {
                this.AboutUpdateStatusText.Value := "Up to date"
                this.AboutUpdateStatusText.SetFont("c666666")
            }
        }

        if this.UpdateButton
            this.UpdateButton.Enabled := true
        if this.AboutUpdateBtn
            this.AboutUpdateBtn.Enabled := true
    }

    static OnDownloadUpdate() {
        if !this.UpdateAvailable {
            this.OnCheckForUpdates()
            return
        }

        result := MsgBox("Download and install Terminal Talk v" UpdateManager.LatestVersion "?`n`nThe application will close and the installer will run.", "Update Available", "YesNo Iconi")
        if result != "Yes"
            return

        if this.UpdateStatusText
            this.UpdateStatusText.Value := "Downloading..."
        if this.UpdateButton
            this.UpdateButton.Enabled := false
        if this.AboutUpdateStatusText
            this.AboutUpdateStatusText.Value := "Downloading..."
        if this.AboutUpdateBtn
            this.AboutUpdateBtn.Enabled := false

        downloadResult := UpdateManager.DownloadUpdate()
        if !downloadResult.success {
            if this.UpdateStatusText
                this.UpdateStatusText.Value := "Download failed"
            if this.UpdateButton
                this.UpdateButton.Enabled := true
            if this.AboutUpdateStatusText
                this.AboutUpdateStatusText.Value := "Download failed"
            if this.AboutUpdateBtn
                this.AboutUpdateBtn.Enabled := true
            return
        }

        UpdateManager.InstallUpdate(downloadResult.path)
    }

    /**
     * Handle Save
     */
    static OnSave() {
        submitted := this.Gui.Submit(false)

        ; Save hotkeys
        currentQuickKey := HotkeyManager.CurrentQuickSTTKey || "^+b"
        currentReviewKey := HotkeyManager.CurrentReviewSTTKey || "^+n"
        currentTTSKey := HotkeyManager.CurrentTTSKey || "^+m"

        if submitted.QuickSTTKey != currentQuickKey
            HotkeyManager.UpdateBinding("QuickSTT", submitted.QuickSTTKey, AppConfig)
        if submitted.ReviewSTTKey != currentReviewKey
            HotkeyManager.UpdateBinding("ReviewSTT", submitted.ReviewSTTKey, AppConfig)
        if submitted.TTSKey != currentTTSKey
            HotkeyManager.UpdateBinding("TTS", submitted.TTSKey, AppConfig)

        ; Save language (dropdown returns index, not text - get text from control)
        AppConfig.Set("General", "Language", submitted.Language)

        ; Save startup options
        this.SetStartupEnabled(submitted.RunOnStartup)
        AppConfig.Set("General", "StartMinimized", submitted.StartMinimized ? "1" : "0")
        AppConfig.Set("General", "ShowNotifications", submitted.ShowNotifications ? "1" : "0")

        ; Save updates & analytics
        AppConfig.Set("Updates", "AutoCheck", submitted.AutoCheckUpdates ? "1" : "0")
        AppConfig.Set("Updates", "Analytics", submitted.AnalyticsEnabled ? "1" : "0")

        ; Save audio device settings
        inputDevice := this.InputDeviceDropdown.Text
        if inputDevice = "System Default"
            inputDevice := ""
        AppConfig.Set("Audio", "InputDevice", inputDevice)

        outputDevice := this.OutputDeviceDropdown.Text
        if outputDevice = "System Default"
            outputDevice := ""
        AppConfig.Set("Audio", "OutputDevice", outputDevice)

        ; Save provider settings
        ModelsTab.SaveAll(AppConfig)
        VoiceTab.SaveAll(AppConfig)

        ; Refresh providers
        Orchestrator.RefreshProviders()

        MsgBox("Settings saved.", "Terminal Talk", "Iconi")
    }

    static IsStartupEnabled() {
        try {
            RegRead("HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Run", "TerminalTalk")
            return true
        } catch {
            return false
        }
    }

    static SetStartupEnabled(enabled) {
        key := "HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Run"
        if enabled {
            exePath := A_ScriptFullPath
            if !A_IsCompiled
                exePath := A_AhkPath ' "' A_ScriptFullPath '"'
            RegWrite('"' exePath '" /startup', "REG_SZ", key, "TerminalTalk")
        } else {
            try RegDelete(key, "TerminalTalk")
        }
    }

    static Uninstall() {
        uninstallerPath := A_ScriptDir "\Uninstall.exe"
        if FileExist(uninstallerPath) {
            this.Close()
            try {
                Run('*RunAs "' uninstallerPath '"')
                ExitApp
            } catch as e {
                MsgBox("Could not start uninstaller: " e.Message, "Error", "IconX")
            }
        } else {
            result := MsgBox("Are you sure you want to uninstall Terminal Talk?`n`nThis will remove startup registry entry and settings.", "Uninstall Terminal Talk", "YesNo Icon!")
            if result = "Yes" {
                try RegDelete("HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Run", "TerminalTalk")
                try FileDelete(AppConfig.FilePath)
                MsgBox("Terminal Talk has been uninstalled.", "Uninstall Complete", "Iconi")
                ExitApp
            }
        }
    }

    static Close() {
        if this.Gui {
            this.Gui.Destroy()
            this.Gui := ""
        }
    }

    static IsVisible() {
        return this.Gui != ""
    }
}
