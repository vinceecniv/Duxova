import QtQuick
import Quickshell.Io

// Runs one command and keeps the last thing it said.
Process {
    id: root

    property string input: ""
    property string lastLine: ""
    property string output: ""
    property string errors: ""
    signal succeeded
    signal failed(string message)

    function start(command, text) {
        if (running)
            return;
        input = text ?? "";
        output = "";
        errors = "";
        lastLine = "";
        root.command = command;
        stdinEnabled = true;
        running = true;
    }

    onStarted: {
        if (input !== "")
            write(input + "\n");
        input = "";
        stdinEnabled = false;
    }
    stdout: SplitParser {
        onRead: line => {
            root.output += line + "\n";
            if (line.trim() !== "")
                root.lastLine = line.trim();
        }
    }
    stderr: SplitParser {
        onRead: line => {
            if (line.trim() !== "")
                root.errors = line.trim();
        }
    }
    onExited: code => {
        if (code === 0)
            succeeded();
        else
            failed(code === 126 ? "" : (errors || lastLine));  // 126: the password question was closed
    }
}
