pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Service {
    id: root
    settings: ({ repositoryScope: "Owned and organizations" })
    property var excludedOrgs: []
    FileView {
        id: excludedOrgsFile
        path: "/home/batsy/.config/quickshell/github-excluded-orgs.json"
        printErrors: false
        onLoaded: {
            try {
                var parsed = JSON.parse(excludedOrgsFile.text())
                root.excludedOrgs = Array.isArray(parsed) ? parsed : []
            } catch (e) { root.excludedOrgs = [] }
        }
        onLoadFailed: function(error) { root.excludedOrgs = [] }
    }
    function toggleOrgExcluded(org) {
        var list = excludedOrgs.slice()
        var idx = list.indexOf(org)
        if (idx >= 0) list.splice(idx, 1)
        else list.push(org)
        excludedOrgs = list
        excludedOrgsFile.setText(JSON.stringify(list))
    }
    function openUrl(url) {
        var value = String(url || "")
        if (value !== "") Quickshell.execDetached(["xdg-open", value])
    }
}
