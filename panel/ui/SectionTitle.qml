import QtQuick
import "../../common"
Text { property var b: ({}); text: b.title || ""; font.pixelSize: Theme.s(16); font.bold: true; color: Theme.text; topPadding: Theme.s(4) }
