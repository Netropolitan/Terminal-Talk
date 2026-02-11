#Requires AutoHotkey v2.0

/**
 * TTSWindows - Windows SAPI.SpVoice Text-to-Speech
 *
 * Uses COM SAPI.SpVoice for local, offline TTS.
 * Supports async speech, pause/resume, voice selection, rate and volume.
 */
class TTSWindows extends TTSBase {
    Name := "Windows SAPI"
    SpVoice := ""
    IsSpeaking := false
    IsPaused := false

    __New(voiceName := "", rate := 0, volume := 100, outputDevice := "") {
        try {
            this.SpVoice := ComObject("SAPI.SpVoice")
            this.SetRate(rate)
            this.SetVolume(volume)
            if voiceName != ""
                this.SetVoice(voiceName)
            if outputDevice != ""
                this.SetAudioOutput(outputDevice)
        } catch as e {
            throw Error("Failed to initialize SAPI: " e.Message)
        }
    }

    /**
     * Speak text asynchronously
     * @param text Text to speak
     * @returns {Object} {success: bool, error: string}
     */
    Speak(text) {
        if !this.SpVoice
            return {success: false, error: "SAPI not initialized"}

        if text = ""
            return {success: false, error: "No text to speak"}

        try {
            ; Stop any current speech first
            if this.IsSpeaking
                this.Stop()

            ; SVSFlagsAsync = 1 (speak asynchronously)
            this.SpVoice.Speak(text, 1)
            this.IsSpeaking := true
            this.IsPaused := false
            return {success: true, error: ""}
        } catch as e {
            return {success: false, error: "Speech failed: " e.Message}
        }
    }

    /**
     * Pause speech at current word
     */
    Pause() {
        if !this.SpVoice || !this.IsSpeaking || this.IsPaused
            return
        try {
            this.SpVoice.Pause()
            this.IsPaused := true
        }
    }

    /**
     * Resume paused speech
     */
    Resume() {
        if !this.SpVoice || !this.IsPaused
            return
        try {
            this.SpVoice.Resume()
            this.IsPaused := false
        }
    }

    /**
     * Stop speech immediately
     */
    Stop() {
        if !this.SpVoice
            return
        try {
            ; If paused, resume first (required before purge)
            if this.IsPaused
                this.SpVoice.Resume()

            ; SVSFPurgeBeforeSpeak = 2 - purge current speech
            this.SpVoice.Speak("", 2)
            this.IsSpeaking := false
            this.IsPaused := false
        }
    }

    /**
     * Check if speech has finished naturally
     * RunningState: 0 = finished, 1 = speaking, 2 = paused
     * @returns {Boolean}
     */
    IsFinished() {
        if !this.SpVoice || !this.IsSpeaking
            return true
        try {
            ; WaitUntilDone with 0 timeout = check without blocking
            done := this.SpVoice.WaitUntilDone(0)
            if done {
                this.IsSpeaking := false
                this.IsPaused := false
                return true
            }
            return false
        } catch {
            this.IsSpeaking := false
            return true
        }
    }

    /**
     * Get list of available SAPI voices
     * @returns {Array} Array of {name, id} objects
     */
    GetVoices() {
        voices := []
        if !this.SpVoice
            return voices

        try {
            voiceCollection := this.SpVoice.GetVoices()
            Loop voiceCollection.Count {
                voice := voiceCollection.Item(A_Index - 1)
                desc := voice.GetDescription()
                voices.Push({name: desc, id: desc})
            }
        }
        return voices
    }

    /**
     * Set voice by name
     * @param voiceName Voice description/name to match
     */
    SetVoice(voiceName) {
        if !this.SpVoice || voiceName = ""
            return

        try {
            voiceCollection := this.SpVoice.GetVoices()
            Loop voiceCollection.Count {
                voice := voiceCollection.Item(A_Index - 1)
                if voice.GetDescription() = voiceName {
                    this.SpVoice.Voice := voice
                    return
                }
            }
        }
    }

    /**
     * Set speech rate (-10 to 10)
     */
    SetRate(rate) {
        if !this.SpVoice
            return
        rate := Max(-10, Min(10, Integer(rate)))
        this.SpVoice.Rate := rate
    }

    /**
     * Set speech volume (0 to 100)
     */
    SetVolume(volume) {
        if !this.SpVoice
            return
        volume := Max(0, Min(100, Integer(volume)))
        this.SpVoice.Volume := volume
    }

    /**
     * Set audio output device by name
     * @param deviceName Name of the output device
     */
    SetAudioOutput(deviceName) {
        if !this.SpVoice || deviceName = ""
            return

        try {
            outputs := this.SpVoice.GetAudioOutputs()
            Loop outputs.Count {
                output := outputs.Item(A_Index - 1)
                if output.GetDescription() = deviceName {
                    this.SpVoice.AudioOutput := output
                    return
                }
            }
        }
    }

    /**
     * Get list of SAPI audio output devices
     * @returns {Array} Array of device name strings
     */
    static GetSAPIOutputs() {
        outputs := []
        try {
            spVoice := ComObject("SAPI.SpVoice")
            collection := spVoice.GetAudioOutputs()
            Loop collection.Count {
                output := collection.Item(A_Index - 1)
                outputs.Push(output.GetDescription())
            }
        }
        return outputs
    }

    /**
     * Test if SAPI is available
     */
    TestConnection() {
        try {
            if this.SpVoice {
                voices := this.SpVoice.GetVoices()
                if voices.Count > 0
                    return {available: true, error: ""}
                return {available: false, error: "No voices installed"}
            }
            return {available: false, error: "SAPI not initialized"}
        } catch as e {
            return {available: false, error: e.Message}
        }
    }
}
