import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import "../../code/Commands.js" as Commands

// 設定ダイアログの「ボタン」ページ。cfg_ で始まるプロパティが、ダイアログのOK・適用で main.qml に届く
KCM.SimpleKCM {
    id: page

    property string cfg_buttons
    property int cfg_columns

    // 編集中のボタン一覧。書き換えたら sync() で cfg_buttons に反映する
    property var items: []
    property string loadError: ""
    // 最後に cfg_buttons と同期した内容。これと違う値が外から来たときだけ読み込み直す
    property string syncedJson

    Component.onCompleted: load()
    onCfg_buttonsChanged: {
        if (cfg_buttons !== page.syncedJson) {
            load();
        }
    }

    function load() {
        var parsed = Commands.parseButtons(cfg_buttons);
        page.items = parsed.buttons;
        page.loadError = parsed.error;
        page.syncedJson = cfg_buttons;
    }

    // 編集中の一覧を設定に書き出す。items 自体は差し替えないので、入力中の欄は作り直されない
    function sync() {
        page.syncedJson = Commands.serializeButtons(page.items);
        page.loadError = "";
        page.cfg_buttons = page.syncedJson;
    }

    function addButton() {
        var next = page.items.slice();
        next.push({ label: "", icon: "", command: "" });
        page.items = next;
        page.sync();
    }

    function removeButton(index) {
        var next = page.items.slice();
        next.splice(index, 1);
        page.items = next;
        page.sync();
    }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        RowLayout {
            Layout.fillWidth: true

            QQC2.Label {
                text: "列数(横に並べる個数):"
            }

            QQC2.SpinBox {
                from: 1
                to: 12
                value: page.cfg_columns
                onValueModified: page.cfg_columns = value
            }
        }

        QQC2.Label {
            visible: page.loadError !== ""
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Kirigami.Theme.negativeTextColor
            text: page.loadError
        }

        Repeater {
            model: page.items

            RowLayout {
                required property var modelData
                required property int index

                Layout.fillWidth: true

                QQC2.TextField {
                    Layout.preferredWidth: 140
                    placeholderText: "名前"
                    text: modelData.label
                    onTextEdited: {
                        page.items[index].label = text;
                        page.sync();
                    }
                }

                QQC2.TextField {
                    Layout.fillWidth: true
                    placeholderText: "コマンド (例: dolphin &)"
                    text: modelData.command
                    onTextEdited: {
                        page.items[index].command = text;
                        page.sync();
                    }
                }

                QQC2.ToolButton {
                    icon.name: "edit-delete-remove"
                    onClicked: page.removeButton(index)

                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.text: "削除"
                }
            }
        }

        QQC2.Button {
            icon.name: "list-add"
            text: "ボタンを追加"
            onClicked: page.addButton()
        }
    }

    footer: QQC2.Label {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Kirigami.Theme.disabledTextColor
        font: Kirigami.Theme.smallFont
        text: "コマンドは bash で実行します。アプリを起動するだけなら末尾に & を付けると終了を待ちません"
    }
}
