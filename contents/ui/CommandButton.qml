import QtQuick
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "../code/Commands.js" as Commands
import "../code/Strings.js" as Strings

// タイル型のボタン1個。クリックすると main.qml がコマンドを実行する
PlasmaComponents.Button {
    id: button

    required property var modelData
    required property int index

    // 表示言語(FullRepresentation が渡す。auto/jp/us)
    property string language: "auto"

    // 設定のボタン定義 {label, type, color, content}
    readonly property var entry: modelData

    text: Commands.buttonTitle(entry)
    enabled: Commands.isRunnable(entry)

    // 設定で色が指定してあるときだけ掛ける色見本(透明なら既定の見た目のまま)
    readonly property bool hasTint: entry.color !== "" && Qt.color(entry.color).a > 0

    Rectangle {
        // プラマのボタンの見た目の上に、設定された色を半分の濃さで重ねる
        anchors.fill: parent
        visible: button.hasTint
        color: button.hasTint ? button.entry.color : "transparent"
        opacity: 0.5
        radius: Kirigami.Units.cornerRadius
    }

    PlasmaComponents.ToolTip {
        // 内容の先頭の行を見せる
        text: Commands.isRunnable(entry)
            ? entry.content.split("\n")[0]
            : Strings.tr(Strings.resolveLang(button.language, Qt.locale().name), "contentUnset")
    }
}
