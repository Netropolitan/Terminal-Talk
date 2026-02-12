#Requires AutoHotkey v2.0

/**
 * AudioRecorder - WAV audio recording via mciSendString
 *
 * Records 16kHz mono 16-bit PCM WAV files optimized for speech recognition.
 * Uses Windows Multimedia API (winmm.dll).
 */
class AudioRecorder {
    static IsRecording := false
    static RecordingStartTime := 0
    static TempDir := A_Temp "\TerminalTalk"
    static CurrentFile := ""
    static MinRecordingMs := 500
    static MaxRecordingMs := 300000  ; 5 minutes
    static MaxRecordingTimer := 0

    /**
     * Check if a microphone is available
     * @returns {Boolean} True if at least one audio input device exists
     */
    static HasMicrophone() {
        numDevs := DllCall("winmm\waveInGetNumDevs")
        return numDevs > 0
    }

    /**
     * Start recording audio
     * @returns {Object} {success: bool, error: string}
     */
    static StartRecording() {
        if this.IsRecording
            return {success: false, error: "Already recording"}

        if !this.HasMicrophone()
            return {success: false, error: "No microphone detected"}

        ; Ensure temp directory exists
        if !DirExist(this.TempDir)
            DirCreate(this.TempDir)

        ; Clean up old temp files (older than 1 hour)
        this.CleanupTempFiles()

        ; Generate temp file path
        this.CurrentFile := this.TempDir "\recording_" A_TickCount ".wav"

        try {
            ; Close any existing alias (ignore error if none exists)
            try this.MCI("close recording")

            ; Open new recording
            this.MCI("open new type waveaudio alias recording")
            this.MCI("set recording time format milliseconds")

            ; Try preferred audio formats in order (driver support varies)
            ; 16kHz mono 16-bit is ideal for speech recognition
            ; Fall back to 22kHz then 44.1kHz if not supported
            formatSet := false
            for rate in [16000, 22050, 44100] {
                try {
                    this.MCI("set recording bitspersample 16")
                    this.MCI("set recording channels 1")
                    this.MCI("set recording samplespersec " rate)
                    this.MCI("set recording bytespersec " (rate * 2))
                    this.MCI("set recording alignment 2")
                    formatSet := true
                    break
                }
            }

            ; If none of the preferred formats worked, record with defaults
            ; (Whisper handles format conversion server-side)

            ; Start recording
            this.MCI("record recording")

            this.IsRecording := true
            this.RecordingStartTime := A_TickCount

            ; Set max recording timer
            this.MaxRecordingTimer := SetTimer(() => this.AutoStop(), -this.MaxRecordingMs)

            return {success: true, error: ""}
        } catch as e {
            this.IsRecording := false
            return {success: false, error: "Recording failed: " e.Message}
        }
    }

    /**
     * Stop recording and save to file
     * @returns {Object} {success: bool, filePath: string, durationMs: int, error: string}
     */
    static StopRecording() {
        if !this.IsRecording
            return {success: false, filePath: "", durationMs: 0, error: "Recording stopped"}

        ; Cancel max recording timer
        if this.MaxRecordingTimer
            SetTimer(this.MaxRecordingTimer, 0)

        durationMs := A_TickCount - this.RecordingStartTime
        this.IsRecording := false

        try {
            ; Stop recording
            this.MCI("stop recording")

            ; Check minimum duration
            if durationMs < this.MinRecordingMs {
                this.MCI("close recording")
                return {success: false, filePath: "", durationMs: durationMs, error: "too_short"}
            }

            ; Save to file
            this.MCI('save recording "' this.CurrentFile '"')
            this.MCI("close recording")

            if !FileExist(this.CurrentFile)
                return {success: false, filePath: "", durationMs: durationMs, error: "Failed to save recording"}

            return {success: true, filePath: this.CurrentFile, durationMs: durationMs, error: ""}
        } catch as e {
            try this.MCI("close recording")
            return {success: false, filePath: "", durationMs: durationMs, error: "Stop failed: " e.Message}
        }
    }

    /**
     * Cancel recording without saving
     */
    static CancelRecording() {
        if !this.IsRecording
            return

        if this.MaxRecordingTimer
            SetTimer(this.MaxRecordingTimer, 0)

        this.IsRecording := false
        try {
            this.MCI("stop recording")
            this.MCI("close recording")
        }
    }

    /**
     * Auto-stop callback for max recording duration
     */
    static AutoStop() {
        if this.IsRecording {
            ; Will be handled by orchestrator
            this.StopRecording()
        }
    }

    /**
     * Get elapsed recording time in milliseconds
     * @returns {Integer} Elapsed ms or 0 if not recording
     */
    static GetElapsedMs() {
        if !this.IsRecording
            return 0
        return A_TickCount - this.RecordingStartTime
    }

    /**
     * Send MCI command string
     * @param command MCI command
     */
    static MCI(command) {
        buf := Buffer(512)
        result := DllCall("winmm\mciSendStringW"
            , "Str", command
            , "Ptr", buf.Ptr
            , "UInt", 256
            , "Ptr", 0
            , "Int")
        if result != 0 {
            errBuf := Buffer(512)
            DllCall("winmm\mciGetErrorStringW", "UInt", result, "Ptr", errBuf.Ptr, "UInt", 256)
            throw Error(StrGet(errBuf))
        }
        return StrGet(buf)
    }

    /**
     * Enumerate audio input (microphone) devices
     * @returns {Array} Array of {name, id} objects
     */
    static GetInputDevices() {
        devices := []
        numDevs := DllCall("winmm\waveInGetNumDevs")
        loop numDevs {
            caps := Buffer(80)  ; WAVEINCAPSW: 2+2+4+64+4+2+2 = 80
            if DllCall("winmm\waveInGetDevCapsW", "UInt", A_Index - 1, "Ptr", caps, "UInt", 80) = 0 {
                name := StrGet(caps.Ptr + 8, 32, "UTF-16")
                devices.Push({name: name, id: A_Index - 1})
            }
        }
        return devices
    }

    /**
     * Enumerate audio output (speaker) devices
     * @returns {Array} Array of {name, id} objects
     */
    static GetOutputDevices() {
        devices := []
        numDevs := DllCall("winmm\waveOutGetNumDevs")
        loop numDevs {
            caps := Buffer(84)  ; WAVEOUTCAPSW: 2+2+4+64+4+2+4+2 = 84
            if DllCall("winmm\waveOutGetDevCapsW", "UInt", A_Index - 1, "Ptr", caps, "UInt", 84) = 0 {
                name := StrGet(caps.Ptr + 8, 32, "UTF-16")
                devices.Push({name: name, id: A_Index - 1})
            }
        }
        return devices
    }

    /**
     * Clean up temp WAV files older than 1 hour
     */
    static CleanupTempFiles() {
        if !DirExist(this.TempDir)
            return

        try {
            Loop Files this.TempDir "\recording_*.wav" {
                if DateDiff(A_Now, A_LoopFileTimeModified, "Minutes") > 60 {
                    try FileDelete(A_LoopFileFullPath)
                }
            }
        }
    }
}
