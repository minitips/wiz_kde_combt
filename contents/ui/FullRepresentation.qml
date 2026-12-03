import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// 全表示(タイルの敷き詰め)。タイルは固定サイズで横に並び、入りきらないと折り返す。
// 縦に入りきらない分はスクロールする
Item {
    id: full

    // タイルの固定サイズ(テーマの標準文字サイズ基準)
    readonly property int tileWidth: Kirigami.Units.gridUnit * 6
    readonly property int tileHeight: Kirigami.Units.gridUnit * 3
    readonly property int gap: Kirigami.Units.smallSpacing
    readonly property bool empty: root.buttons.length === 0

    // 右クリックメニューで使う、本体側が用意している操作(無い場合は null)
    readonly property var configureAction: Plasmoid.internalAction("configure")
    readonly property var removeAction: Plasmoid.internalAction("remove") || Plasmoid.action("remove")

    implicitWidth: tileWidth * 3 + gap * 2
    implicitHeight: tileHeight * 4 + gap * 3
    Layout.minimumWidth: tileWidth
    Layout.minimumHeight: tileHeight
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight

    QQC2.ScrollView {
        id: scroll

        anchors.fill: parent
        clip: true

        Flow {
            id: tiles

            // 折り返しの幅。横方向はスクロールさせず、縦だけスクロールする
            width: scroll.width
            spacing: full.gap

            Repeater {
                model: root.buttons

                CommandButton {
                    width: full.tileWidth
                    height: full.tileHeight
                    onClicked: root.execute(index, this)
                }
            }
        }
    }

    // 右クリックでメニューを出す。左クリックやホイールは下の部品へ素通りする
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: contextMenu.popup()
    }

    PlasmaComponents.Menu {
        id: contextMenu

        PlasmaComponents.MenuItem {
            visible: full.configureAction !== null
            text: full.configureAction ? full.configureAction.text : "設定…"
            icon.name: "configure"
            onTriggered: full.configureAction.trigger()
        }

        PlasmaComponents.MenuSeparator {
            visible: full.removeAction !== null
        }

        PlasmaComponents.MenuItem {
            visible: full.removeAction !== null
            text: full.removeAction ? full.removeAction.text : "ウィジェットを削除"
            icon.name: "edit-delete"
            onTriggered: full.removeAction.trigger()
        }
    }

    PlasmaComponents.Label {
        anchors.centerIn: parent
        visible: full.empty
        wrapMode: Text.Wrap
        text: root.loadError !== "" ? root.loadError : "ボタンがありません。設定で追加してください"
        color: root.loadError !== "" ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.disabledTextColor
    }
}
