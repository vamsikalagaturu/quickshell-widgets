pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool dnd: false

    function setDnd(on) {
        dnd = on
        Quickshell.execDetached(["swaync-client", "-sw", on ? "-dn" : "-df"])
    }

    Process {
        running: true
        command: ["swaync-client", "-sw", "-D"]
        stdout: StdioCollector { onStreamFinished: root.dnd = text.trim() === "true" }
    }
    Process {
        id: subscriber
        running: true
        command: ["swaync-client", "-s"]
        stdout: SplitParser {
            onRead: line => { try { root.dnd = !!JSON.parse(line).dnd } catch (e) {} }
        }
        onExited: resubscribe.start()
    }
    // swaync restarts (e.g. on config reload) end the subscription.
    Timer { id: resubscribe; interval: 3000; onTriggered: subscriber.running = true }
}
