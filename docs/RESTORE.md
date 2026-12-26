# Geri alma / Restore

AppleTunel kapanırken aldığı ağ anlık görüntüsünü geri yükler. Anlık görüntü artık tek Wi-Fi kaydı değil, etkin servislerin paketidir. Eski tek kayıt dosyaları da okunur. Dock ortam değişkenleri `launch-environment.json` içinden geri alınır.

Uygulama açılamıyorsa:

```bash
./scripts/uninstall.sh
```

veya her etkin servis için:

```bash
networksetup -listallnetworkservices
networksetup -setautoproxystate "Wi-Fi" off
networksetup -setwebproxystate "Wi-Fi" off
networksetup -setsecurewebproxystate "Wi-Fi" off
networksetup -setsocksfirewallproxystate "Wi-Fi" off
launchctl unsetenv HTTP_PROXY
launchctl unsetenv HTTPS_PROXY
launchctl unsetenv ALL_PROXY
launchctl unsetenv NO_PROXY
```

Anlık görüntü dosyası:

`~/Library/Application Support/AppleTunel/network-snapshot.json`

Bu dosya varsa ve içeriği okunabiliyorsa helper ile geri yükleyin:

```bash
/path/to/AppleTunel.app/Contents/Library/LaunchServices/AppleTunelHelper restore \
  "$HOME/Library/Application Support/AppleTunel/network-snapshot.json"
```

Snapshot yoksa proxy ayarları körlemesine eski haline yazılmaz. Önce mevcut durumu görün:

```bash
networksetup -getautoproxyurl "Wi-Fi"
scutil --proxy
```

If AppleTunel cannot start, run `./scripts/uninstall.sh` or turn PAC, HTTP, HTTPS, and SOCKS off on each enabled service. Do not invent a previous PAC URL when no snapshot exists.
