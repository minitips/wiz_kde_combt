import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "../code/Commands.js" as Commands
import "../code/Strings.js" as Strings

// 全表示(タイルの敷き詰め)。設定の列数でウィジェットの幅を割った大きさのタイルを並べる。
// 横は設定の列数で固定、あふれた分は下段に移動する。縦に入りきらない分はスクロールする
Item {
    id: full

    // タイルの高さは固定(幅は列数で割って決める。テーマの標準文字サイズ基準)
    readonly property int cardHeight: Kirigami.Units.gridUnit * 3
    readonly property int minCardWidth: Kirigami.Units.gridUnit * 4
    readonly property int gap: Kirigami.Units.smallSpacing
    readonly property bool empty: root.buttons.length === 0

    // 右クリックメニューで使う、本体側が用意している操作(無い場合は null)
    readonly property var configureAction: Plasmoid.internalAction("configure")
    readonly property var removeAction: Plasmoid.internalAction("remove") || Plasmoid.action("remove")

    // 設定の列数で並べたときの、ちょうどの幅を既定サイズにする
    implicitWidth: minCardWidth * root.gridColumns + gap * (root.gridColumns - 1)
    implicitHeight: cardHeight * 4 + gap * 3
    Layout.minimumWidth: minCardWidth
    Layout.minimumHeight: cardHeight
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight

    QQC2.ScrollView {
        id: scroll

        anchors.fill: parent
        clip: true
        // カードは幅にちょうど収まるので、横にはスクロールしない
        QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

        Grid {
            id: tiles

            columns: root.gridColumns
            spacing: full.gap

            Repeater {
                model: root.buttons

                CommandButton {
                    language: root.lang
                    width: (scroll.width - full.gap * (root.gridColumns - 1)) / root.gridColumns
                    height: full.cardHeight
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

        // セット1〜5(表示中のセットにチェックマーク)
        Repeater {
            model: Commands.setCount

            PlasmaComponents.MenuItem {
                required property int index

                text: Strings.tr(root.lang, "setN", index + 1)
                icon.name: root.setData.active === index ? "dialog-ok" : ""
                onTriggered: root.setActive(index)
            }
        }

        PlasmaComponents.MenuSeparator {}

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
        text: root.loadError !== "" ? root.loadError : Strings.tr(root.lang, "noButtons")
        color: root.loadError !== "" ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.disabledTextColor
    }
}
