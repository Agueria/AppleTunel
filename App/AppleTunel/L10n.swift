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
            "Şeffaf Network Extension, sistem proxy okumayan uygulamaları yakalar. Developer ID ve Network Extension entitlement yoksa Faz 1 devam eder.",
            "Transparent Network Extension captures apps that ignore the system proxy. Without a Developer ID and Network Extension entitlement, Phase 1 stays active."
        )
    }
    static var launchAtLogin: String { t("Oturum açılışında başlat", "Launch at login") }
    static var launchAtLoginHint: String {
        t(
            "Mac açılınca AppleTunel menü çubuğunda durur ve leftover PAC kontrolü çalışır.",
            "After login, AppleTunel stays in the menu bar and checks for leftover PAC."
        )
    }
    static var proxiedApps: String { t("Proxy ile uygulama aç", "Open app with proxy") }
    static var proxiedAppsHint: String {
        t(
            "Sistem proxy okumayan masaüstü uygulamalarını HTTP_PROXY / HTTPS_PROXY ile başlatır. Önce yerel proxy çalışır.",
            "Starts desktop apps that ignore the system proxy with HTTP_PROXY / HTTPS_PROXY. The local proxy is started first."
        )
    }
    static var chooseApp: String { t("Uygulama seç", "Choose app") }
    static var suggestedExclusions: String { t("Önerilen dışlamalar", "Suggested exclusions") }
    static var addSuggestedExclusion: String { t("Dışla", "Exclude") }
    static var phase2Status: String { t("Network Extension", "Network Extension") }
    static var phase2Unavailable: String { t("Kullanılamıyor", "Unavailable") }
    static var phase2Ready: String { t("Hazır", "Ready") }
    static var exclusionHint: String {
        t("Bu site açılmıyorsa dışlama listesine ekleyin.", "If a site fails to load, add it to the exclusion list.")
    }
    static var menuHint: String {
        t("Sol tık menüyü, sağ tık Çık’ı açar.", "Left-click opens the menu. Right-click opens Quit.")
    }
}
