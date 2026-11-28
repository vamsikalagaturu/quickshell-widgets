import QtQuick
import "../ui" as UI
import "../services/github" as GitHub

UI.SectionPage {
    id: root
    sectionName: "GitHub"
    property var service: GitHub.GithubService
    property string markAllSnapshot: ""
    property string tab: ""
    property bool showAll: false
    readonly property int listCap: 5

    function age(value) {
        var t = Date.parse(String(value || ""))
        if (!isFinite(t)) return ""
        var minutes = Math.max(0, Math.floor((Date.now() - t) / 60000))
        if (minutes < 1) return "just now"
        if (minutes < 60) return minutes + "m"
        if (minutes < 1440) return Math.floor(minutes / 60) + "h"
        return Math.floor(minutes / 1440) + "d"
    }
    function open(url) { service.openUrl(url); closeRequested() }
    function markAll() {
        if (markAllSnapshot) {
            var snapshot = markAllSnapshot
            markAllSnapshot = ""
            confirmTimer.stop()
            service.markAllNotificationsRead(snapshot)
        } else {
            markAllSnapshot = service.prepareMarkAllNotificationsRead()
            if (markAllSnapshot) confirmTimer.restart()
        }
    }
    Timer { id: confirmTimer; interval: 4000; onTriggered: root.markAllSnapshot = "" }
    Connections {
        target: root.service
        function onNotificationsRevisionChanged() { root.markAllSnapshot = ""; confirmTimer.stop() }
    }
    function selectTab(t) { if (tab !== t) { tab = t; showAll = false; reset(); scrollToTop() } }

    readonly property var failingPrs: service.myPullRequests.filter(pr => service.isBrokenCheck(String(pr.checks || "")))
    readonly property string urgentTab: service.reviewRequests.length ? "reviews" : failingPrs.length ? "prs"
                                      : service.failedActions.length ? "ci" : service.notifications.length ? "inbox" : "prs"
    readonly property string shownTab: tab || urgentTab

    function checkRank(pr) {
        var c = String(pr.checks || "")
        return service.isBrokenCheck(c) ? 0 : service.isRunningCheck(c) ? 1 : c === "SUCCESS" ? 3 : 2
    }
    function prRow(pr) {
        var check = String(pr.checks || "NONE")
        var broken = service.isBrokenCheck(check), running = service.isRunningCheck(check)
        return { id: "pr:" + pr.url, icon: "git-pull-request", title: String(pr.title || ""),
            sub: String(pr.repository || "") + " #" + pr.number + " · " + age(pr.createdAt),
            trail: "chip", value: check === "SUCCESS" ? "Pass" : broken ? "Failed" : running ? "Running" : "No checks",
            tone: check === "SUCCESS" ? "ok" : broken ? "danger" : running ? "warn" : "accent",
            activate: () => root.open(pr.url) }
    }
    function reviewRow(pr) {
        return { id: "review:" + pr.url, icon: "eye", title: String(pr.title || ""),
            sub: String(pr.repository || "") + (pr.number ? " #" + pr.number : "") + " · " + age(pr.createdAt),
            trail: "chip", value: "Review", tone: "warn", activate: () => root.open(pr.url) }
    }
    function ciRow(run) {
        return { id: "ci:" + run.id, icon: "circle-alert", title: String(run.name || "Workflow") + (run.title ? " · " + run.title : ""),
            sub: [run.repository, run.branch, age(run.updatedAt)].filter(Boolean).join(" · "),
            trail: "chip", value: String(run.conclusion || "failed").replace(/_/g, " "), tone: "danger",
            activate: () => root.open(run.url) }
    }
    function reasonLabel(r) {
        var map = { review_requested: "review requested", mention: "mentioned", ci_activity: "CI", assign: "assigned",
                    author: "your thread", comment: "comment", state_change: "state change", subscribed: "watching", team_mention: "team mention" }
        return map[r] || String(r || "").replace(/_/g, " ")
    }
    function notificationRow(n) {
        return { id: "notification:" + n.id, icon: "bell", title: String(n.title || ""),
            sub: [n.repository, reasonLabel(n.reason), age(n.updatedAt)].filter(Boolean).join(" · "),
            trail: "buttons", buttons: [{ icon: "check", action: "read" }],
            activate: () => root.open(n.url),
            button: () => service.markNotificationRead(String(n.id || "")) }
    }
    function issueRow(i) {
        return { id: "issue:" + i.url, icon: "circle-dot", title: String(i.title || ""),
            sub: String(i.repository || "") + (i.number ? " #" + i.number : "") + " · " + age(i.createdAt || i.updatedAt),
            trail: "none", activate: () => root.open(i.url) }
    }
    function capped(rows, id) {
        if (query.trim() || showAll || rows.length <= listCap) return rows
        return rows.slice(0, listCap).concat([{ id: id + "-more", icon: "chevron-down", title: "Show all " + rows.length,
                                               trail: "none", activate: () => root.showAll = true }])
    }

    blocks: {
        var prs = service.myPullRequests.slice().sort((a, b) => checkRank(a) - checkRank(b)).map(prRow)
        var reviews = service.reviewRequests.map(reviewRow)
        var ci = service.failedActions.map(ciRow)
        var inbox = service.notifications.map(notificationRow)
        var issues = service.assignedIssues.map(issueRow)
        var running = service.actions.length
        var t = shownTab
        var updated = age(service.fetchedAt)
        var header = { type: "tiles",
            title: service.login ? "@" + service.login : "GitHub",
            note: service.state === "error" ? service.message : updated ? "updated " + (updated === "just now" ? updated : updated + " ago") : "",
            noteTone: service.state === "error" ? "danger" : "",
            action: service.loading ? "Refreshing…" : "Refresh", busy: service.loading,
            onAction: () => { if (!service.loading) service.refresh() },
            items: [
                { icon: "eye", label: "Reviews", value: reviews.length, sub: reviews.length ? "waiting on you" : "none waiting",
                  tone: reviews.length ? "warn" : "", on: t === "reviews", activate: () => root.selectTab("reviews") },
                { icon: "git-pull-request", label: "My PRs", value: service.myPullRequestsTotal,
                  sub: failingPrs.length ? failingPrs.length + " failing" : "all green",
                  tone: failingPrs.length ? "danger" : "", on: t === "prs", activate: () => root.selectTab("prs") },
                { icon: "circle-alert", label: "CI failing", value: ci.length,
                  sub: ci.length ? String(service.failedActions[0].repository || "") : running ? running + " running" : "nothing failing",
                  tone: ci.length ? "danger" : "", on: t === "ci", activate: () => root.selectTab("ci") },
                { icon: "bell", label: "Inbox", value: inbox.length + issues.length,
                  sub: inbox.length + " unread" + (issues.length ? " · " + issues.length + " issues" : ""),
                  tone: "", on: t === "inbox", activate: () => root.selectTab("inbox") }
            ] }
        var all = !!query.trim()
        var out = [header]
        if (all || t === "reviews")
            out.push({ type: "group", title: "Review requests", rows: capped(reviews, "reviews") })
        if (all || t === "prs")
            out.push({ type: "group", title: "My pull requests · failing first", rows: capped(prs, "prs") })
        if (all || t === "ci")
            out.push({ type: "group", title: "Failed workflow runs", rows: capped(ci, "ci") })
        if (all || t === "inbox") {
            out.push({ type: "group", title: "Notifications", action: markAllSnapshot ? "Confirm?" : "Mark all read",
                       onAction: root.markAll, rows: capped(inbox, "inbox") })
            if (issues.length) out.push({ type: "group", title: "Assigned issues", rows: capped(issues, "issues") })
        }
        var emptyText = { reviews: "No review requests", prs: "No open pull requests", ci: "No failed runs", inbox: "Inbox zero" }
        for (var b of out) if (b.type === "group" && !b.rows.length) b.rows = [{ title: emptyText[t] || "Nothing here", trail: "none" }]
        return out
    }
}
