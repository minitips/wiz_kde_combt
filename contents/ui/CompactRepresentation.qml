import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

// パネルに置いたときの表示(アイコン1個)。クリックするとタイルの並びをポップアップで開く
Item {
    id: compact

    // 横置きのパネルでは幅を高さに、縦置きでは高さを幅に合わせて、正方形の場所を取る
    Layout.minimumWidth: Plasmoid.formFactor === PlasmaCore.Types.Horizontal ? height : Kirigami.Units.iconSizes.small
    Layout.minimumHeight: Plasmoid.formFactor === PlasmaCore.Types.Vertical ? width : Kirigami.Units.iconSizes.small
    Layout.preferredWidth: Layout.minimumWidth
    Layout.preferredHeight: Layout.minimumHeight

    Kirigami.Icon {
        anchors.centerIn: parent
        width: Math.min(compact.width, compact.height)
        height: width
        source: Plasmoid.icon || "utilities-terminal"
        active: mouseArea.containsMouse
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded
    }
}
