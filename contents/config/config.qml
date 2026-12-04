import QtQuick
import org.kde.plasma.configuration
import "../code/Strings.js" as Strings

// 設定ダイアログの左メニュー。表示言語(設定の language)に従って名前を切り替える。
// 設定が読めない環境ではシステムの言語に従う(未対応言語は English にフォールバック)
ConfigModel {
    id: model

    readonly property string lang: {
        var setting = "auto";
        try {
            if (typeof Plasmoid !== "undefined" && Plasmoid.configuration) {
                setting = Plasmoid.configuration.language;
            }
        } catch (e) {
            // Plasmoid の設定が無い環境では auto に倒す
        }
        return Strings.resolveLang(setting, Qt.locale().name);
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
