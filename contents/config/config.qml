import QtQuick
import QtQuick.LocalStorage as LS
import org.kde.plasma.configuration
import "../code/Strings.js" as Strings

// 設定ダイアログの左メニュー。表示言語(設定の language)に従って名前を切り替える。
// この場面では Plasmoid の設定が読めないため、言語ページが localStorage に書いた値を
// ダイアログを開いたときに読む(つまり左メニューは設定を開き直したときに切り替わる)。
// 値が無いときは OS の言語に従い、未対応言語は English にフォールバックする
ConfigModel {
    id: model

    property string lang: Strings.resolveLang("auto", Qt.locale().name)

    Component.onCompleted: {
        var rows = null;
        var db = null;
        try {
            db = LS.LocalStorage.openDatabaseSync("wiz_kde_combt", "1.0", "language bridge", 4096);
            db.transaction(function(tx) {
                tx.executeSql("CREATE TABLE IF NOT EXISTS kv(k TEXT UNIQUE, v TEXT)");
                rows = tx.executeSql("SELECT v FROM kv WHERE k = 'language'");
            });
        } catch (e) {
            // DB が使えないときは自動判定のまま
        }
        if (rows !== null && rows.rows.length > 0) {
            model.lang = Strings.resolveLang(rows.rows[0].v, Qt.locale().name);
        }
    }

    ConfigCategory {
        name: Strings.tr(model.lang, "catButtons")
        icon: "utilities-terminal"
        source: "config/ConfigGeneral.qml"
    }

    ConfigCategory {
        name: Strings.tr(model.lang, "catBackup")
        icon: "document-save"
        source: "config/ConfigBackup.qml"
    }

    ConfigCategory {
        name: Strings.tr(model.lang, "catLanguage")
        icon: "preferences-desktop-locale"
        source: "config/ConfigLanguage.qml"
    }
}

