#Requires AutoHotkey v2.0

/**
 * STTWindows - Windows Speech Recognition via PowerShell
 *
 * Uses System.Speech.Recognition.SpeechRecognitionEngine (.NET)
 * Free, offline, pre-installed on Windows 10/11.
 */
class STTWindows extends STTBase {
    Name := "Windows Speech Recognition"
    static Timeout := 30000  ; 30 seconds

    /**
     * Transcribe WAV file using Windows Speech Recognition
     * @param filePath Path to WAV file
     * @param language Language code (e.g., "en-US")
     * @returns {Object} {success: bool, text: string, error: string}
     */
    Transcribe(filePath, language := "en-US") {
        if !FileExist(filePath)
            return {success: false, text: "", error: "Audio file not found"}

        try {
            ; Build PowerShell script for speech recognition
            ; NOTE: Continuation sections in AHK v2 are literal - must concatenate variables
            psScript := "$ProgressPreference = 'SilentlyContinue'`n"
                . "Add-Type -AssemblyName System.Speech`n"
                . "$recognizer = New-Object System.Speech.Recognition.SpeechRecognitionEngine([System.Globalization.CultureInfo]::CreateSpecificCulture('" . language . "'))`n"
                . "$grammar = New-Object System.Speech.Recognition.DictationGrammar`n"
                . "$recognizer.LoadGrammar($grammar)`n"
                . "$recognizer.SetInputToWaveFile('" . filePath . "')`n"
                . "try {`n"
                . "    $result = $recognizer.Recognize()`n"
                . "    if ($result -ne $null) {`n"
                . "        Write-Output $result.Text`n"
                . "    } else {`n"
                . "        Write-Output '##NO_SPEECH##'`n"
                . "    }`n"
                . "} catch {`n"
                . "    Write-Output ('##ERROR##' + $_.Exception.Message)`n"
                . "} finally {`n"
                . "    $recognizer.Dispose()`n"
                . "}`n"

            ; Execute via PowerShell
            shell := ComObject("WScript.Shell")
            ; Use -Command with encoded command to avoid escaping issues
            encodedBytes := Buffer(StrPut(psScript, "UTF-16") - 2)
            StrPut(psScript, encodedBytes, "UTF-16")

            ; Base64 encode the script
            size := 0
            DllCall("crypt32\CryptBinaryToStringA"
                , "Ptr", encodedBytes
                , "UInt", encodedBytes.Size
                , "UInt", 0x40000001  ; BASE64 | NOCRLF
                , "Ptr", 0
                , "UInt*", &size)

            b64Buf := Buffer(size)
            DllCall("crypt32\CryptBinaryToStringA"
                , "Ptr", encodedBytes
                , "UInt", encodedBytes.Size
                , "UInt", 0x40000001
                , "Ptr", b64Buf
                , "UInt*", &size)

            encodedCommand := StrGet(b64Buf, "CP0")

            ; Run PowerShell with encoded command
            tempDir := A_Temp "\TerminalTalk"
            if !DirExist(tempDir)
                DirCreate(tempDir)
            tempOutput := tempDir "\stt_output_" A_TickCount ".txt"
            cmd := 'cmd.exe /c powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand ' encodedCommand ' > "' tempOutput '" 2>nul'

            shell.Run(cmd, 0, true)

            ; Read output (wait briefly if file hasn't been flushed)
            if !FileExist(tempOutput) {
                Sleep(200)
                if !FileExist(tempOutput)
                    return {success: false, text: "", error: "No speech detected"}
            }

            output := Trim(FileRead(tempOutput), " `t`r`n")
            try FileDelete(tempOutput)

            ; Strip any CLIXML content that leaked through
            if InStr(output, "#< CLIXML")
                output := RegExReplace(output, "#< CLIXML\s*", "")
            if InStr(output, "<Objs")
                output := RegExReplace(output, "<Objs[\s\S]*?</Objs>", "")
            output := Trim(output, " `t`r`n")

            ; Check for errors
            if SubStr(output, 1, 9) = "##ERROR##"
                return {success: false, text: "", error: SubStr(output, 10)}

            if output = "##NO_SPEECH##" || output = ""
                return {success: false, text: "", error: "No speech detected"}

            return {success: true, text: output, error: ""}
        } catch as e {
            return {success: false, text: "", error: "Windows STT error: " e.Message}
        }
    }

    /**
     * Test if Windows Speech Recognition is available
     */
    TestConnection() {
        try {
            shell := ComObject("WScript.Shell")
            exec := shell.Exec('powershell.exe -NoProfile -NonInteractive -Command "Add-Type -AssemblyName System.Speech; Write-Output OK"')
            output := ""
            while !exec.StdOut.AtEndOfStream
                output .= exec.StdOut.ReadLine()

            if InStr(output, "OK")
                return {available: true, error: ""}
            else
                return {available: false, error: "System.Speech assembly not available"}
        } catch as e {
            return {available: false, error: e.Message}
        }
    }
}
