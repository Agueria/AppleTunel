# AppleTunel

Mac için gizlilik odaklı, sistem genelinde çalışan bir HTTPS bağlantı uygulaması. DNS sorgularını ISS yerine DNS-over-HTTPS ile çözer, trafiği yerel bir proxy üzerinden geçirir ve TLS el sıkışmasını böler. Amaç, ağdaki izleme ve müdahaleye karşı daha kontrollü, daha kararlı bir gezinme sağlamaktır.

## Ne işe yarar

AppleTunel menü çubuğunda durur. Sol tık sade paneli açar. Sağ tık **Aç / Kapat**, **Ayarlar** ve **Çık** menüsünü açar.

Açılınca yerel bir SOCKS5 + HTTP proxy başlatır. Sistem PAC, HTTP, HTTPS ve SOCKS ayarları bu proxy’ye yönlenir. Dock’tan açılan uygulamalar da aynı sistem proxy’sini ve oturum ortam değişkenlerini görür. Dışlama listesindeki adlar doğrudan gider. Kapatınca her ağ servisinin anlık görüntüsü geri yüklenir.

Ana panelde yalnızca **Otomatik** ve **Elle** vardır. Elle seçilince geçerli yöntem görünür; tüm yöntem listesi **Ayarlar → Özelleştir** içindedir.

Varsayılan yöntem sırası Split 2 ile başlar. Açılışta ve ağ değişince otomatik kip TLS 1.3 ve TLS 1.2 bağlantılarını ölçer. Başarılı yöntem o ağ parmak izi ve, el sıkışma tutunca, site adı için saklanır.

## Neden yerel proxy

macOS’ta Windows’taki paket sürücüleri yoktur. AppleTunel bu yüzden kullanıcı alanında çalışır: SOCKS5, CONNECT, DoH, ClientHello ayrıştırma ve Split/Disorder/OOB davranışını Swift ile uygular. Sahte paket + düşük TTL ilk sürümde yoktur.

## Kurulum

Gereksinim: macOS 14+, Apple Silicon veya Intel. Bu depo şu an ad-hoc imzalı Faz 1 paket üretir.

Hazır paket için [Releases](https://github.com/Agueria/AppleTunel/releases) sayfasındaki `AppleTunel.zip` dosyasını indirin.

Homebrew tap:

```bash
brew tap Agueria/appletunel https://github.com/Agueria/homebrew-appletunel
brew trust agueria/appletunel
brew install --cask appletunel
```

Kaynakdan derlemek için:

```bash
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
./scripts/build.sh
open dist/AppleTunel.app
```

İlk açılışta Gatekeeper “AppleTunel hasar görmüş / açılamıyor” diyebilir. Ad-hoc imza ve notarization olmadığı içindir:

1. Finder’da uygulamaya sağ tıklayıp **Aç**.
2. Gerekirse: `xattr -dr com.apple.quarantine dist/AppleTunel.app`

Developer ID ve notarization sonraki dağıtım adımıdır.

Ayrıcalıklı yardımcı `SMAppService` ile kaydedilebilir. İmza veya onay yoksa proxy yazımı yönetici parolası isteyen yedek yola düşer.

## Kullanım

1. Menü çubuğundaki kalkan simgesine sol tıklayın. Sağ tık **Çık** menüsünü açar.
2. **Aç** deyin. Sistem proxy ayarı değişmeden önce onay istenir; `networksetup` için yönetici parolası gerekebilir.
3. Yöntemi Otomatik bırakın. Belirli bir yöntem için **Elle** seçip **Özelleştir** veya **Ayarlar**’a gidin.
4. Bir site bozulursa **Ayarlar → Dışlamalar** listesine ekleyin. Tanılama bir adı `proxy`, `method` veya `dns` diye işaretlerse aynı yerde tek tıkla dışlanabilir. Varsayılan dışlamalar: `sahibinden.com`, `vercel.com`.
5. **Test et** IPv4 DNS, IPv6 DNS, doğrudan TLS, proxy TLS ve QUIC/HTTP/3 sonucunu ayırır. Rapor kopyalanabilir.
6. Sistem proxy okumayan bir masaüstü uygulaması için **Ayarlar → Proxy ile uygulama aç** kullanın.
7. İsterseniz **Ayarlar → Oturum açılışında başlat** seçin. Açılışta leftover PAC kontrolü çalışır.
8. **Kapat** proxy’yi durdurur ve ağ ayarlarını geri alır.
9. Kaldırmak için **Ayarlar → Kaldır** veya `./scripts/uninstall.sh`.

Açtıktan sonra Dock’taki uygulamaları bir kez kapatıp yeniden açın. Yeni süreçler güncel proxy ve ortam değişkenlerini alır.

Uyku, uyanma ve ağ değişiminde proxy ile sistem ayarları yeniden doğrulanır. Proxy yoksa ve PAC hâlâ AppleTunel dosyasını gösteriyorsa ayarlar geri alınır.

Yerel deneme, sistem ayarına dokunmadan:

```bash
dist/AppleTunel.app/Contents/MacOS/AppleTunel --serve
curl --proxy http://127.0.0.1:19473 https://example.com
```

## Yerel test ortamında ölçülen sonuç

26 Aralık 2026, yerel test ortamı, bu ISS:

- Sistem DNS bazı HTTPS adları için `195.175.254.2` döndü.
- Cloudflare DoH gerçek adresleri verdi.
- Doğrudan TLS, self-signed sertifika ile düştü.
- AppleTunel proxy üzerinden HTTPS 200 ve TLS 1.2 el sıkışması tamamlandı.
- Sistem proxy kapalı bırakıldı; canlı deneme yalnızca yerel proxy ile yapıldı.
- Yerel test ortamındaki `curl 8.7.1` Features satırında HTTP3 yoktur; tanılama QUIC’i `unsupported` olarak ayırır.

Bu ölçüm tüm ağlar için garanti değildir.

## Sınırlar

- Faz 1, sistem proxy’sini veya `HTTP_PROXY` / SOCKS ortam değişkenlerini okuyan uygulamaları kapsar. Safari, çoğu güncelleyici ve birçok Dock uygulaması buna girer. Kendi ağ yığınını kullanan süreçler için Ayarlar’daki başlatıcı veya Faz 2 gerekir.
- PAC UDP/QUIC yakalamaz. Tanılama HTTP/3’ü ayrı gösterir; bu sürüm QUIC kestiğini iddia etmez.
- 53. port DNS yakalanıyorsa sistem DNS’ini 1.1.1.1 yapmak yetmeyebilir. Proxy içi DoH A ve AAAA kayıtlarını çözer; tanılama IPv4 ve IPv6 zehirlenmesini ayrı gösterir. Proxy kullanmayan süreç hâlâ ISS DNS’ini görebilir.
- Şeffaf Network Extension uygulama paketindedir. Developer ID ve Network Extension entitlement yokken etkinleşmez; Faz 1 çalışmaya devam eder.
- Resmi `brew install --cask appletunel` Homebrew Cask kaydı Apple notarization ister. Şimdilik tap kullanılır.

## Geri alma

Ayrıntı: [docs/RESTORE.md](docs/RESTORE.md).

```bash
networksetup -setautoproxystate Wi-Fi off
networksetup -setwebproxystate Wi-Fi off
networksetup -setsecurewebproxystate Wi-Fi off
networksetup -setsocksfirewallproxystate Wi-Fi off
./scripts/uninstall.sh
```

## Geliştirme

```bash
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
swift test
./scripts/verify-app.sh
```

GitHub Actions her push ve pull request’te `swift test`, universal build ve `verify-app.sh` çalıştırır; `AppleTunel.zip` artifact olarak yüklenir. `v*` etiketi Release iş akışını çalıştırır ve zip’i GitHub Releases’e koyar. Developer ID sırları varsa imza ve notarization denenir.

Mimari: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)  
Test notları: [docs/TESTING.md](docs/TESTING.md)

## Atıf

Önceki açık kaynak çalışmalar [NOTICE](NOTICE) içindedir.

## Sorumluluk

Bu yazılım cihazınızdaki DNS ve HTTPS trafiğini yerel olarak yönlendirir. Kullanım sizin sorumluluğunuzdadır. ISS, hedef site ve macOS sürümü sonucu değiştirir.

---

# AppleTunel (English)

AppleTunel is a privacy-minded macOS menu bar app. It resolves DNS over HTTPS, sends traffic through a local SOCKS5/HTTP proxy, and splits the TLS handshake so browsing stays more controlled on networks that inspect or interfere with connections.

Left-click opens the compact panel. Right-click opens Turn On / Settings / Quit. The panel only offers Automatic and Manual; the full method list lives in Settings.

When enabled, AppleTunel sets PAC, HTTP, HTTPS, and SOCKS on every active network service and publishes proxy environment variables for apps launched from the Dock. Turning it off restores the snapshot. Settings can launch a desktop app with those variables, remember a working method per host, show IPv6 DNS poison separately, and optionally start at login.

Phase 1 works without a Developer ID, using ad-hoc signing. A privileged helper is used when it is registered; otherwise the app falls back to an administrator prompt.

Build:

```bash
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
./scripts/build.sh
```

If Gatekeeper blocks the ad-hoc app, right-click → Open, or clear quarantine with `xattr -dr com.apple.quarantine`.

Turning the app on changes system proxy settings after confirmation and may ask for an administrator password. Restart Dock apps once after turning it on. If the app cannot start, see [docs/RESTORE.md](docs/RESTORE.md).

On 26 December 2026 the local test environment saw poisoned DNS and failed direct TLS. Through the local proxy, HTTPS succeeded. That measurement is specific to this network.

Apps that ignore both the system proxy and proxy environment variables need the Settings launcher or Phase 2. Phase 2 stays inactive without a Developer ID and Network Extension entitlement. PAC does not intercept QUIC. Download builds from GitHub Releases. Until notarization, install with the Homebrew tap rather than the official cask.
