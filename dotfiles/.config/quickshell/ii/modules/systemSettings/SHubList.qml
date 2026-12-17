import QtQuick
import QtQuick.Layouts

// Rows leading to the sub-pages of a category
SGroup {
    id: root
    property string parentId: ""
    property var subtitles: ({})
    Repeater {
        model: Object.keys(SysApp.pages).filter(k => SysApp.pages[k].parent === root.parentId)
        SRow {
            required property string modelData
            icon: SysApp.pages[modelData].icon ?? "settings"
            iconColor: SysTheme.fg
            title: SysApp.pages[modelData].title
            subtitle: root.subtitles[modelData] ?? ""
            minHeight: 64
            clickable: true
            onClicked: SysApp.open(modelData)
        }
    }
}
