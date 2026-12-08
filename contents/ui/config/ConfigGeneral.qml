import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs as QtDlg
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support
import org.kde.kquickcontrols as KQuickControls
import "../../code/Commands.js" as Commands
import "../../code/Strings.js" as Strings

// 設定ダイアログの「ボタン」ページ。cfg_ で始まるプロパティが、ダイアログのOK・適用で main.qml に届く
KCM.SimpleKCM {
    id: page

    property string cfg_buttons
    property string cfg_sets
    property int cfg_columns
    property string cfg_language: "auto"

    // 編集中のセット(0-4)。右クリックメニューで切り替える5セットのどれを編集するか
    property int editSet: 0

    // 編集中のボタン一覧(= 選択したセットの中身)。書き換えたら sync() で cfg_sets に反映する
    property var items: []
    property string loadError: ""
    // 最後に cfg_sets と同期した内容。これと違う値が外から来たときだけ読み込み直す
    property string syncedJson
    // 簡易エディターで編集中のボタンの位置(-1 = 閉じている)
    property int editingIndex: -1
    // 書き出しの連番(実行の識別子に使う)
    property int exportSeq: 0
    // 種類の変更など、items の中身への直接書き換えをした回数。
    // 配列の参照は変わらないので変更通知が出ず、行の表示の束縛が再評価されない。
    // 表示に関わる書き換えのたびに進めて、束縛を作り直させる
    property int rev: 0

    // アプリ検索(exec 用)。インストール済み .desktop の一覧キャッシュ
    property var appList: []
    // スクリプト用。管理フォルダの .py の一覧キャッシュ(名前の重なり避けに使う)
    property var scriptList: []
    // アプリ検索ダイアログで反映する行(-1 = 閉じている)
    property int appRow: -1

    // 文字列を現在の言語で引く(cfg_language の変化で束縛が作り直される)
    function tr(key) {
        var args = [Strings.resolveLang(page.cfg_language, Qt.locale().name), key]
            .concat(Array.prototype.slice.call(arguments, 1));
        return Strings.tr.apply(null, args);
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

    // 種類の選択肢(表示名は言語に従う)
    readonly property var typeOptions: [
        { id: "command", name: page.tr("typeCommand") },
        { id: "desktop", name: page.tr("typeDesktop") },
        { id: "script", name: page.tr("typeScript") }
    ]

    // セットの選択肢(1〜5。表示名は言語に従う)
    readonly property var setOptions: {
        var opts = [];
        for (var i = 1; i <= Commands.setCount; i++) {
            opts.push({ id: i, name: page.tr("setN", i) });
        }
        return opts;
    }

    function typeName(id) {
        var list = page.typeOptions;
        for (var i = 0; i < list.length; i++) {
            if (list[i].id === id) {
                return list[i].name;
            }
        }
        return id;
    }

    Component.onCompleted: {
        load();
        scanApps();
        scanScripts();
    }

    // インストール済みアプリの一覧を取り直す(結果は appList へ)
    function scanApps() {
        page.exportSeq++;
        exporter.run(Commands.buildSource(Commands.scanAppsCommand(), page.exportSeq), function(result) {
            page.appList = Commands.parseAppList(result.stdout);
        });
    }

    // アプリ検索ダイアログを開く(対象は index 番目のボタン)
    function openAppSearch(index) {
        page.appRow = index;
        appSearchField.text = "";
        if (page.appList.length === 0) {
            scanApps();
        }
        appSearchDialog.open();
    }

    // スクリプト置き場の一覧を取り直す(結果は scriptList へ)
    function scanScripts() {
        page.exportSeq++;
        exporter.run(Commands.buildSource(Commands.scanScriptsCommand(), page.exportSeq), function(result) {
            page.scriptList = Commands.parseScriptList(result.stdout);
        });
    }

    // ファイル読み込みダイアログを開く(対象は index 番目のボタン)
    function openScriptLoad(index) {
        page.appRow = index;
        scriptStatus.text = "";
        scriptFileDialog.open();
    }

    // file:// の URL をパスに直して取り込む(ドラッグ&ドロップ用)
    function loadScriptUrl(url) {
        var s = String(url);
        if (s.indexOf("file://") === 0) {
            s = decodeURIComponent(s.substring(7));
        }
        page.loadScriptPath(s);
    }

    // .py を管理フォルダへ取り込み、行の内容に登録する。
    // 登録先は combt の管理フォルダ(wiz_combt_scripts)。名前が空欄ならスクリプト名も入れる
    function loadScriptPath(srcPath) {
        var s = String(srcPath);
        if (page.appRow < 0 || s === "") {
            return;
        }
        if (s.slice(-3).toLowerCase() !== ".py") {
            scriptStatus.text = page.tr("scriptNotPy");
            return;
        }
        scriptStatus.text = "";
        // 管理フォルダの中身を選んだ場合はコピーせずそのまま登録する
        // (同じ場所への cp になるのでエラーになるため)
        if (s.indexOf("/wiz_combt_scripts/") >= 0) {
            registerScript(s);
            return;
        }
        var dest = Commands.nextScriptPath(page.scriptList, s);
        page.exportSeq++;
        exporter.run(Commands.buildSource(Commands.loadScriptCommand(s, dest), page.exportSeq), function(result) {
            if (Commands.isOk(result)) {
                registerScript(dest);
                scanScripts();
            } else {
                scriptStatus.text = page.tr("scriptFail").replace("%1", Commands.summaryLine(result));
            }
        });
    }

    // 行の内容にスクリプトのパスを登録する。名前が空欄ならスクリプト名も入れる
    function registerScript(path) {
        page.items[page.appRow].content = path;
        if (page.items[page.appRow].label === "") {
            page.items[page.appRow].label = path.substring(path.lastIndexOf("/") + 1).replace(/\.py$/i, "");
        }
        page.rev++;
        page.sync();
    }

    // 検索ダイアログで選んだアプリを、exec を付けたコマンドとして反映する。
    // 名前が空欄のときはアプリ名も入れる
    function pickApp(app) {
        page.items[page.appRow].content = Commands.appCommand(app.exec);
        if (page.items[page.appRow].label === "") {
            page.items[page.appRow].label = app.name;
        }
        page.rev++;
        page.sync();
        appSearchDialog.close();
    }

    // 検索語で絞り込んだアプリ一覧(検索欄・一覧の変化で作り直される)
    readonly property var filteredApps: {
        var f = appSearchField.text.toLowerCase();
        var out = [];
        for (var i = 0; i < page.appList.length && out.length < 30; i++) {
            var a = page.appList[i];
            var hay = (a.name + " " + a.exec + " " + a.id).toLowerCase();
            if (f === "" || hay.indexOf(f) >= 0) {
                out.push(a);
            }
        }
        return out;
    }

    // Commands.js は言語に中立な識別子を返すので、ここで文言に直す
    function errorText(parsed) {
        if (parsed.errorId === "parseFailed") {
            return page.tr("errParse").replace("%1", parsed.errorDetail);
        }
        if (parsed.errorId === "notList") {
            return page.tr("errNotList");
        }
        return "";
    }

    function load() {
        var d = Commands.parseSets(page.cfg_sets, page.cfg_buttons);
        page.items = d.sets[page.editSet];
        page.loadError = errorText(d);
        page.syncedJson = page.cfg_sets;
    }

    // 編集中のセットを items で差し替えて sets 全体を設定に書き出す。
    // 表示中(active)は変えずに維持する。items 自体は差し替えないので、入力中の欄は作り直されない
    function sync() {
        var d = Commands.parseSets(page.cfg_sets, page.cfg_buttons);
        d.sets[page.editSet] = page.items;
        page.syncedJson = Commands.serializeSets(d.active, d.sets);
        page.loadError = "";
        page.cfg_sets = page.syncedJson;
    }

    onCfg_setsChanged: {
        if (cfg_sets !== page.syncedJson) {
            load();
        }
    }

    onEditSetChanged: load()

    function addButton() {
        var next = page.items.slice();
        next.push({ label: "", type: "command", color: "", content: "" });
        page.items = next;
        page.sync();
    }

    function removeButton(index) {
        var next = page.items.slice();
        next.splice(index, 1);
        page.items = next;
        page.sync();
    }

    // 簡易エディターで index 番目の内容を開く。スクリプトのときはファイルの中身を読んでから開く
    function openEditor(index) {
        page.editingIndex = index;
        if (page.items[index].type === "script") {
            if (page.items[index].content === "") {
                contentArea.text = "";
                editorDialog.open();
                return;
            }
            page.exportSeq++;
            exporter.run(Commands.buildSource(Commands.readScriptCommand(page.items[index].content), page.exportSeq), function(result) {
                contentArea.text = Commands.isOk(result) ? result.stdout : "";
                editorDialog.open();
            });
            return;
        }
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
                ? page.tr("exportOk")
                : page.tr("exportFail").replace("%1", Commands.summaryLine(result));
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
                text: page.tr("editSetLabel")
            }

            QQC2.ComboBox {
                textRole: "name"
                model: page.setOptions
                currentIndex: page.editSet
                onActivated: function(newIndex) {
                    page.editSet = newIndex;
                }
            }

            QQC2.Label {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: Kirigami.Theme.disabledTextColor
                font: Kirigami.Theme.smallFont
                text: page.tr("setEditNote")
            }
        }

        RowLayout {
            Layout.fillWidth: true

            QQC2.Label {
                text: page.tr("columnsLabel")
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

        QQC2.Label {
            id: scriptStatus

            // スクリプト読み込みの失敗表示(成功時はパス表示に反映されるので出さない)
            visible: text !== ""
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Kirigami.Theme.negativeTextColor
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
                    placeholderText: page.tr("namePh")
                    text: row.modelData.label
                    onTextEdited: {
                        page.items[row.index].label = text;
                        page.sync();
                    }
                }

                QQC2.ComboBox {
                    // 種類(コマンド / .desktop)。選び方で起動方法が変わる
                    textRole: "name"
                    model: page.typeOptions
                    currentIndex: Commands.typeIndex(row.rowType)
                    onActivated: function(newIndex) {
                        page.items[row.index].type = page.typeOptions[newIndex].id;
                        page.rev++;
                        page.sync();
                    }
                }

                KQuickControls.ColorButton {
                    // ボタンに掛ける色。透明にすれば既定の見た目に戻る
                    showAlphaChannel: true
                    color: page.items[row.index].color !== "" ? page.items[row.index].color : "transparent"
                    onAccepted: function(newColor) {
                        page.items[row.index].color = newColor.a > 0 ? newColor.toString() : "";
                        page.sync();
                    }

                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.text: page.tr("colorTip")
                }

                QQC2.TextField {
                    // 「コマンド」の種類は1行の入力欄
                    visible: row.rowType === "command"
                    Layout.fillWidth: true
                    Layout.minimumWidth: 200
                    placeholderText: page.tr("cmdPh")
                    text: row.rowContent
                    onTextEdited: {
                        page.items[row.index].content = text;
                        page.sync();
                    }
                }

                QQC2.ToolButton {
                    // exec 用: インストール済みアプリから選んで、exec を付けたコマンドを内容に入れる
                    visible: row.rowType === "command"
                    icon.name: "system-search"
                    onClicked: page.openAppSearch(row.index)

                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.text: page.tr("appTip")
                }

                RowLayout {
                    // 「.desktop」の種類は複数行になるので簡易エディターで編集する
                    visible: row.rowType === "desktop"
                    Layout.fillWidth: true

                    QQC2.Button {
                        text: page.tr("editContent")
                        onClicked: page.openEditor(row.index)
                    }

                    QQC2.Label {
                        // 内容の先頭の行を軽い確認用に出す
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        color: Kirigami.Theme.disabledTextColor
                        text: row.rowContent === "" ? page.tr("contentUnsetShort") : row.rowContent.split("\n")[0]
                    }
                }

                Item {
                    // 「スクリプト」の種類はパス表示+編集/読み込み。.py のドロップも受け取る
                    visible: row.rowType === "script"
                    Layout.fillWidth: true
                    implicitHeight: scriptRow.implicitHeight

                    DropArea {
                        anchors.fill: parent

                        onDropped: (drop) => {
                            if (drop.hasUrls && drop.urls.length > 0) {
                                page.appRow = row.index;
                                page.loadScriptUrl(drop.urls[0]);
                            }
                        }
                    }

                    RowLayout {
                        id: scriptRow

                        anchors.fill: parent

                        QQC2.Label {
                            // スクリプトの登録先(管理フォルダのパス)。確認用の表示
                            Layout.fillWidth: true
                            elide: Text.ElideMiddle
                            color: row.rowContent === "" ? Kirigami.Theme.disabledTextColor : Kirigami.Theme.textColor
                            text: row.rowContent === "" ? page.tr("contentUnsetShort") : row.rowContent
                        }

                        QQC2.Button {
                            // スクリプトの中身を編集する(保存でファイルに書き戻す)
                            text: page.tr("editContent")
                            onClicked: page.openEditor(row.index)
                        }

                        QQC2.Button {
                            // .py を選んで管理フォルダへ取り込む
                            text: page.tr("loadBtn")
                            onClicked: page.openScriptLoad(row.index)

                            QQC2.ToolTip.visible: hovered
                            QQC2.ToolTip.text: page.tr("loadTip")
                        }
                    }
                }

                QQC2.ToolButton {
                    icon.name: "edit-delete-remove"
                    onClicked: page.removeButton(row.index)

                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.text: page.tr("deleteTip")
                }
            }
        }

        QQC2.Button {
            icon.name: "list-add"
            text: page.tr("addBtn")
            onClicked: page.addButton()
        }

        RowLayout {
            Layout.fillWidth: true

            QQC2.Button {
                icon.name: "document-export"
                text: page.tr("exportBtnJson")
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
        title: page.editingIndex >= 0 ? page.tr("editorTitle", page.typeName(page.items[page.editingIndex].type)) : page.tr("editorTitle", "")
        width: 560
        height: 420

        QQC2.TextArea {
            id: contentArea

            anchors.fill: parent
            wrapMode: TextEdit.Wrap
            font.family: "monospace"
            placeholderText: page.tr("editorPlaceholder")
        }

        footer: QQC2.DialogButtonBox {
            QQC2.Button {
                text: page.tr("cancelBtn")
                onClicked: editorDialog.reject()
            }

            QQC2.Button {
                text: page.tr("saveBtn")
                onClicked: {
                    if (page.editingIndex >= 0) {
                        if (page.items[page.editingIndex].type === "script") {
                            // スクリプトはファイルに書き戻す(内容欄はパスのまま)
                            if (page.items[page.editingIndex].content !== "") {
                                page.exportSeq++;
                                var p = page.items[page.editingIndex].content;
                                var text = contentArea.text;
                                exporter.run(Commands.buildSource(Commands.writeScriptCommand(p, text), page.exportSeq), function(result) {});
                            }
                        } else {
                            page.items[page.editingIndex].content = contentArea.text;
                        }
                        // 内容の先頭行の表示などを行に反映させる
                        page.rev++;
                        page.sync();
                    }
                    editorDialog.accept();
                }
            }
        }
    }

    QQC2.Dialog {
        // exec 用: インストール済みアプリを検索して選ぶダイアログ
        id: appSearchDialog

        parent: QQC2.Overlay.overlay
        anchors.centerIn: parent
        modal: true
        title: page.tr("appDialogTitle")
        width: 520
        height: 460

        ColumnLayout {
            anchors.fill: parent

            QQC2.TextField {
                id: appSearchField

                Layout.fillWidth: true
                placeholderText: page.tr("appSearchPh")
            }

            QQC2.Label {
                visible: page.filteredApps.length === 0
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: Kirigami.Theme.disabledTextColor
                text: page.tr("appSearchEmpty")
            }

            QQC2.ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    model: page.filteredApps

                    delegate: QQC2.ItemDelegate {
                        required property var modelData

                        text: modelData.name
                        width: ListView.view ? ListView.view.width : 0
                        onClicked: page.pickApp(modelData)

                        contentItem: ColumnLayout {
                            spacing: 0

                            QQC2.Label {
                                text: modelData.name
                                font.bold: true
                            }

                            QQC2.Label {
                                Layout.fillWidth: true
                                text: modelData.exec
                                elide: Text.ElideRight
                                color: Kirigami.Theme.disabledTextColor
                                font: Kirigami.Theme.smallFont
                            }
                        }
                    }
                }
            }
        }
    }

    QtDlg.FileDialog {
        // スクリプトファイル(.py)を選んで管理フォルダへ取り込む
        id: scriptFileDialog

        nameFilters: ["Python (*.py)"]
        onAccepted: page.loadScriptUrl(selectedFile)
    }

    footer: QQC2.Label {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Kirigami.Theme.disabledTextColor
        font: Kirigami.Theme.smallFont
        text: page.tr("generalFooter")
    }
}
