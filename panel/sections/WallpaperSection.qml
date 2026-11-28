import QtQuick
import "../ui" as UI
import "../services/wallpaper" as Wallpaper

UI.SectionPage {
    id: root
    sectionName: "Wallpaper"
    blocks: [
        { type: "hero", icon: "image",
          title: Wallpaper.WallpaperService.currentPath ? Wallpaper.WallpaperService.nameOf(Wallpaper.WallpaperService.currentPath) : "No wallpaper detected",
          sub: Wallpaper.WallpaperService.outputSummary + " · crop on apply",
          chips: Wallpaper.WallpaperService.currentPath ? [{ label: "Current" }] : [] },
        { type: "thumbs", title: "Library", onMissingThumb: item => Wallpaper.WallpaperService.requestThumb(item.path), items: Wallpaper.WallpaperService.files.filter(path => {
            var q = root.query.trim().toLowerCase()
            return !q || "wallpaper".indexOf(q) >= 0 || "library".indexOf(q) >= 0 || Wallpaper.WallpaperService.nameOf(path).toLowerCase().indexOf(q) >= 0
        }).map(path => ({
            name: Wallpaper.WallpaperService.nameOf(path), path: path, thumb: Wallpaper.WallpaperService.thumbFor(path),
            current: Wallpaper.WallpaperService.currentPaths.indexOf(path) >= 0,
            activate: () => Wallpaper.WallpaperService.apply(path)
        })) }
    ]
    Component.onCompleted: Wallpaper.WallpaperService.refresh()
    onVisibleChanged: if (visible) Wallpaper.WallpaperService.refresh()
}
