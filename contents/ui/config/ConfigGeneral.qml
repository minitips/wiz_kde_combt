import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support
import org.kde.kquickcontrols as KQuickControls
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
    // 簡易エディターで編集中のボタンの位置(-1 = 閉じている)
    property int editingIndex: -1
    // 書き出しの連番(実行の識別子に使う)
    property int exportSeq: 0
    // 種類の変更など、items の中身への直接書き換えをした回数。
    // 配列の参照は変わらないので変更通知が出ず、行の表示の束縛が再評価されない。
    // 表示に関わる書き換えのたびに進めて、束縛を作り直させる
    property int rev: 0

    Component.onCompleted: load()
    onCfg_buttonsChanged: {
        if (cfg_buttons !== page.syncedJson) {
            load();
        }
    }

    // 行の表示が読む値。rev を読んでおくことで、rev が進んだときに束縛が作り直される
    function rowTypeAt(i) {
        void page.rev;
        return page.items[i].type;
    }

    function rowContentAt(i) {
        void page.rev;
        return page.items[i].content;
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
        next.push({ label: "", type: "command", content: "" });
        page.items = next;
        page.sync();
    }

    function removeButton(index) {
        var next = page.items.slice();
        next.splice(index, 1);
        page.items = next;
        page.sync();
    }

    // 簡易エディターで index 番目の内容を開く
    function openEditor(index) {
        page.editingIndex = index;
        contentArea.text = page.items[index].content;
        editorDialog.open();
    }

    // 編集中の内容を構造化データ(JSON)のファイルに書き出す
    function exportJson() {
        page.exportSeq++;
        var command = "printf '%s' " + Commands.shellQuote(Commands.serializeButtons(page.items))
            + " > \"$HOME/wiz_combt_buttons.json\"";
        exporter.run(Commands.buildSource(command, page.exportSeq), function(result) {
            exportStatus.text = Commands.isOk(result)
                ? "書き出しました: ~/wiz_combt_buttons.json"
                : "書き出せませんでした: " + Commands.summaryLine(result);
        });
    }

    // 設定ページからもコマンドを実行できるようにする(書き出しで使う)
    P5Support.DataSource {
        id: exporter

        engine: "executable"
        connectedSources: []
        property var callback: null

        function run(command, callback) {
            exporter.callback = callback;
            connectSource(command);
        }

        onNewData: (sourceName, data) => {
            disconnectSource(sourceName);
            if (exporter.callback) {
                exporter.callback({
                    exitCode: data["exit code"],
                    exitStatus: data["exit status"],
                    stdout: data["stdout"] || "",
                    stderr: data["stderr"] || ""
                });
            }
        }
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
                id: row

                required property var modelData
                required property int index

                // 種類・内容。items への直接書き換えに反応させるため page の関数経由で読む
                readonly property string rowType: page.rowTypeAt(index)
                readonly property string rowContent: page.rowContentAt(index)

                Layout.fillWidth: true

                QQC2.TextField {
                    Layout.preferredWidth: 120
                    placeholderText: "名前"
                    text: row.modelData.label
                    onTextEdited: {
                        page.items[row.index].label = text;
                        page.sync();
                    }
                }

                QQC2.ComboBox {
                    // 種類(コマンド / ネイティブ実行 / .desktop)。選び方で起動方法が変わる
                    textRole: "name"
                    model: Commands.types
                    currentIndex: Commands.typeIndex(row.rowType)
                    onActivated: function(newIndex) {
                        page.items[row.index].type = Commands.types[newIndex].id;
                        page.rev++;
                        page.sync();
                    }
                }

                KQuickControls.ColorButton {
                    // ボタンに掛ける色。透明にすれば既定の見た目に戻る
                    showAlphaChannel: true
                    dialogTitle: "ボタンの色"
                    color: page.items[row.index].color !== "" ? page.items[row.index].color : "transparent"
                    onAccepted: function(newColor) {
                        page.items[row.index].color = newColor.a > 0 ? newColor.toString() : "";
                        page.sync();
                    }

                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.text: "ボタンに掛ける色。透明にすると既定の見た目"
                }

                QQC2.TextField {
                    // 「コマンド」「ネイティブ実行」の種類は1行の入力欄
                    visible: row.rowType !== "desktop"
                    Layout.fillWidth: true
                    Layout.minimumWidth: 200
                    placeholderText: row.rowType === "native"
                        ? "プログラム (例: dolphin)"
                        : "コマンド (例: dolphin &)"
                    text: row.rowContent
                    onTextEdited: {
                        page.items[row.index].content = text;
                        page.sync();
                    }
                }

                RowLayout {
                    // 「.desktop」の種類は複数行になるので簡易エディターで編集する
                    visible: row.rowType === "desktop"
                    Layout.fillWidth: true

                    QQC2.Button {
                        text: "内容を編集…"
                        onClicked: page.openEditor(row.index)
                    }

                    QQC2.Label {
                        // 内容の先頭の行を軽い確認用に出す
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        color: Kirigami.Theme.disabledTextColor
                        text: row.rowContent === "" ? "(未設定)" : row.rowContent.split("\n")[0]
                    }
                }

                QQC2.ToolButton {
                    icon.name: "edit-delete-remove"
                    onClicked: page.removeButton(row.index)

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

        RowLayout {
            Layout.fillWidth: true

            QQC2.Button {
                icon.name: "document-export"
                text: "JSONを書き出す"
                onClicked: page.exportJson()
            }

            QQC2.Label {
                id: exportStatus

                Layout.fillWidth: true
                elide: Text.ElideRight
                color: Kirigami.Theme.disabledTextColor
            }
        }
    }

    QQC2.Dialog {
        // .desktop などの複数行の内容を書く簡易エディター
        id: editorDialog

        parent: QQC2.Overlay.overlay
        anchors.centerIn: parent
        modal: true
        title: page.editingIndex >= 0 ? "内容を編集 (" + Commands.typeName(page.items[page.editingIndex].type) + ")" : "内容を編集"
        width: 560
        height: 420

        QQC2.TextArea {
            id: contentArea

            anchors.fill: parent
            wrapMode: TextEdit.Wrap
            font.family: "monospace"
            placeholderText: ".desktop の内容を書きます\n例:\n[Desktop Entry]\nType=Application\nName=メモ\nExec=kwrite"
        }

        footer: QQC2.DialogButtonBox {
            QQC2.Button {
                text: "キャンセル"
                onClicked: editorDialog.reject()
            }

            QQC2.Button {
                text: "保存"
                onClicked: {
                    if (page.editingIndex >= 0) {
                        page.items[page.editingIndex].content = contentArea.text;
                        // 内容の先頭行の表示などを行に反映させる
                        page.rev++;
                        page.sync();
                    }
                    editorDialog.accept();
                }
            }
        }
    }

    footer: QQC2.Label {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Kirigami.Theme.disabledTextColor
        font: Kirigami.Theme.smallFont
        text: "「コマンド」は bash で実行します。アプリを起動するだけなら末尾に & を付けると終了を待ちません。「ネイティブ実行」は exec でシェルを置き換えて、書いたプログラムを直接起動します(1プログラム+引数)。「.desktop」は kioclient で起動します。ボタンの内容は「JSONを書き出す」で ~/wiz_combt_buttons.json に保存できます"
    }
}
