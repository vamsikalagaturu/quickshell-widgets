import Quickshell
import "usage" as Usage
import "launcher" as Launcher
import "clipboard" as Clipboard
import "powermenu" as Powermenu
import "panel" as Panel
import "osd" as Osd
import "calendar" as Calendar
import "keybinds" as Keybinds
import "calc" as Calc
import "recorder" as Recorder

// All widgets in one quickshell process: one QML engine instead of one per widget.
// Each folder still runs alone for testing: quickshell -p <folder>
ShellRoot {
    Usage.Usage {}
    Launcher.Launcher {}
    Clipboard.Clipboard {}
    Powermenu.Powermenu {}
    Panel.Panel {}
    Osd.Osd {}
    Calendar.Calendar {}
    Keybinds.Keybinds {}
    Calc.Calc {}
    Recorder.Recorder {}
}
