import QtQuick
import org.kde.plasma.components as PlasmaComponents
import "../code/Commands.js" as Commands

// タイル型のボタン1個(固定サイズ)。クリックすると main.qml がコマンドを実行する
PlasmaComponents.Button {
    id: button

    required property var modelData
    required property int index

    // 設定のボタン定義 {label, command}
    readonly property string label: modelData.label
    readonly property string command: modelData.command

    text: Commands.buttonTitle(button)
    enabled: Commands.isRunnable(button)

    PlasmaComponents.ToolTip {
        text: button.command
    }
}
