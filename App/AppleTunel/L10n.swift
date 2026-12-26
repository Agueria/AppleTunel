import Foundation

enum L10n {
    static var isTurkish: Bool {
        Locale.current.language.languageCode?.identifier == "tr"
    }

    static func t(_ tr: String, _ en: String) -> String {
        isTurkish ? tr : en
    }

    static var appName: String { "AppleTunel" }
    static var enable: String { t("Aç", "Turn On") }
    static var disable: String { t("Kapat", "Turn Off") }
    static var test: String { t("Test et", "Test") }
    static var settings: String { t("Ayarlar", "Settings") }
    static var quit: String { t("Çık", "Quit") }
    static var status: String { t("Durum", "Status") }
    static var statusOn: String { t("Açık", "On") }
    static var statusOff: String { t("Kapalı", "Off") }
    static var method: String { t("Yöntem", "Method") }
    static var automatic: String { t("Otomatik", "Automatic") }
    static var manual: String { t("Elle", "Manual") }
    static var customize: String { t("Özelleştir", "Customize") }
    static var customizeHint: String {
        t(
            "Ana menü sade kalır. Yöntemi burada tek tek seçebilirsiniz.",
            "The menu stays simple. Choose a specific method here."
        )
    }
    static var helper: String { t("Yardımcı", "Helper") }
    static var helperReady: String { t("Hazır", "Ready") }
    static var helperFallback: String { t("Yönetici yedeği", "Administrator fallback") }
    static var registerHelper: String { t("Yardımcıyı kaydet", "Register helper") }
    static var uninstall: String { t("Kaldır", "Uninstall") }
    static var uninstallHint: String {
        t(
            "Ağ ayarlarını geri yükler ve AppleTunel destek dosyalarını siler. Snapshot yoksa PAC körlemesine eski haline yazılmaz.",
            "Restores network settings and deletes AppleTunel support files. Without a snapshot, PAC is not guessed back."
        )
    }
    static var exclusions: String { t("Dışlamalar", "Exclusions") }
    static var diagnostics: String { t("Tanılama", "Diagnostics") }
    static var copyReport: String { t("Raporu kopyala", "Copy report") }
    static var addExclusion: String { t("Ekle", "Add") }
    static var confirmPACTitle: String { t("Sistem proxy ayarı değişecek", "System proxy settings will change") }
    static var confirmPACBody: String {
        t(
            "AppleTunel, etkin ağ servislerinde PAC, HTTP, HTTPS ve SOCKS ayarını yerel dinleyiciye yönlendirecek. Dock’tan açılan uygulamalar da bu ayarları kullanır. Kapatınca önceki ayarlar geri yüklenir. Devam edilsin mi?",
            "AppleTunel will point PAC, HTTP, HTTPS, and SOCKS on each active network service at the local listener. Apps opened from the Dock use these settings too. Turning it off restores the previous settings. Continue?"
        )
    }
    static var confirm: String { t("Devam et", "Continue") }
    static var cancel: String { t("Vazgeç", "Cancel") }
    static var phase2Note: String {
        t(
            "Şeffaf Network Extension bu sürümde kapalı. Faz 1 yerel proxy, PAC, HTTP/HTTPS/SOCKS ve Dock ortam değişkenlerini kullanır.",
            "Transparent Network Extension is off in this build. Phase 1 uses a local proxy, PAC, HTTP/HTTPS/SOCKS, and Dock environment variables."
        )
    }
    static var exclusionHint: String {
        t("Bu site açılmıyorsa dışlama listesine ekleyin.", "If a site fails to load, add it to the exclusion list.")
    }
    static var menuHint: String {
        t("Sol tık menüyü, sağ tık Çık’ı açar.", "Left-click opens the menu. Right-click opens Quit.")
    }
}
