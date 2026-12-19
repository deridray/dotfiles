import QtQuick
import QtQuick.Layouts
import "../services"

ColumnLayout {
    id: group
    required property string title
    property string icon: ""
    property string detail: ""
    default property alias items: body.data
    Layout.fillWidth: true
    spacing: 5
    DashRule { visible: group.items.length > 0 }
    ColumnLayout {
        id: body
        Layout.fillWidth: true
        spacing: 5
    }
}
