on run
    launchMPV("")
end run

on open selectedFiles
    set fileArguments to ""
    repeat with selectedFile in selectedFiles
        set fileArguments to fileArguments & " " & quoted form of POSIX path of selectedFile
    end repeat
    launchMPV(fileArguments)
end open

on launchMPV(fileArguments)
    set launcherPath to POSIX path of (path to resource "launch.sh")
    try
        do shell script quoted form of launcherPath & fileArguments
    on error errorMessage
        display alert "Unable to start mpv" message errorMessage as critical
    end try
end launchMPV
