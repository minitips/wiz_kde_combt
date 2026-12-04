import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.LocalStorage as LS
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import "../../code/Strings.js" as Strings

// 設定ダイアログの「言語」ページ。ウィジェットの表示言語(auto/jp/us)を選ぶ。
// 設定はウィジェットごとに JSON で保持され、未対応の OS 言語では English にフォールバックする
KCM.SimpleKCM {
    id: page

    property string cfg_language: "auto"
    property int cfg_columns

    function tr(key) {
        var args = [Strings.resolveLang(page.cfg_language, Qt.locale().name), key]
            .concat(Array.prototype.slice.call(arguments, 1));
        return Strings.tr.apply(null, args);
    }

    // 選んだ言語を localStorage にも書く(左メニューは設定を開き直したときにこれを読む)
    onCfg_languageChanged: writeLangBridge(page.cfg_language)

    function writeLangBridge(value) {
        var db = null;
        try {
            db = LS.LocalStorage.openDatabaseSync("wiz_kde_combt", "1.0", "language bridge", 4096);
            db.transaction(function(tx) {
                tx.executeSql("CREATE TABLE IF NOT EXISTS kv(k TEXT UNIQUE, v TEXT)");
                tx.executeSql("INSERT OR REPLACE INTO kv(k, v) VALUES('language', ?)", [value]);
            });
        } catch (e) {
            // DB が使えないときは左メニューの連携だけが働かない(言語設定自体は通常どおり有効)
        }
    }

    // 選択肢(cfg_language の変化で表示も作り直される)
    readonly property var options: [
        { id: "auto", name: page.tr("langAuto") },
        { id: "jp", name: page.tr("langJa") },
        { id: "us", name: page.tr("langUs") }
    ]

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: page.tr("langDesc")
        }

        RowLayout {
            QQC2.Label {
                text: page.tr("languageLabel")
            }

            QQC2.ComboBox {
                textRole: "name"
                model: page.options
                currentIndex: Strings.langIndex(page.cfg_language)
                onActivated: function(newIndex) {
                    page.cfg_language = page.options[newIndex].id;
                }
            }
        }

        Kirigami.Separator {
            Layout.fillWidth: true
        }

        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Kirigami.Theme.disabledTextColor
            font: Kirigami.Theme.smallFont
            text: page.tr("langNote")
        }
    }
}
