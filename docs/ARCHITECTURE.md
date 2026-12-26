# Architecture

AppleTunel has two engines that share `AppleTunelCore`.

## Phase 1 (current)

1. Local SOCKS5 + HTTP CONNECT/GET proxy on `127.0.0.1:19473`.
2. Destination names are resolved with DNS-over-HTTPS to `1.1.1.1` / `9.9.9.9`. A and AAAA records are both requested. The last working DoH server is remembered. Each DoH request times out after 5 seconds. System DNS is not trusted.
3. The first TLS ClientHello is rewritten with the selected desync method, except for excluded hosts. Default automatic order starts with Split 2. The chosen method is stored per network fingerprint (`interface|gateway|SSID`) and, after a successful handshake, per host.
4. A PAC file sends excluded domains and localhost `DIRECT`; other HTTP/HTTPS names go to the local proxy.
5. On enable, every enabled network service receives PAC plus HTTP, HTTPS, and SOCKS pointing at the local listener. The previous values are snapshotted first.
6. GUI session variables `HTTP_PROXY`, `HTTPS_PROXY`, `ALL_PROXY`, and `NO_PROXY` are set so newly launched Dock apps inherit the local proxy. Previous values are snapshotted and restored.
7. Settings can launch a chosen `.app` with those proxy variables. This covers desktop apps that ignore the system proxy.
8. A watchdog restores the snapshot if the proxy dies. Intentional proxy restarts do not trip the watchdog.
9. Sleep, wake, and `NWPathMonitor` updates re-check the proxy and system settings. A new network reuses a saved method or remeasures.
10. Privileged `networksetup` writes use the helper Unix socket when it answers ping, otherwise an administrator prompt. There is no general root shell.
11. Leftover PAC is restored only when a snapshot exists and the current auto-proxy URL is AppleTunel’s PAC file. This check also runs at launch.
12. Launch at login is optional and uses `SMAppService.mainApp`.
13. Diagnostics compare system A and AAAA answers with DoH separately, so IPv4 and IPv6 poison are reported apart. A site marked `proxy`, `method`, or `dns` can be added to the exclusion list from Settings.

The menu bar uses `NSStatusItem`: left click opens the compact panel, right click opens Turn On / Settings / Quit. The full method list is in Settings.

## Phase 2

`NETransparentProxyProvider` is packaged as `AppleTunel.app/Contents/Library/SystemExtensions/app.appletunel.AppleTunelProxy.systemextension`. It intercepts outbound TCP 80/443 except exclusions and private addresses, resolves names with DoH, and applies the same desync engine. Activation needs a Developer ID signature, the Network Extension entitlement, and user approval. Without those, the host app leaves Phase 1 in place. `handleNewFlow` returns `false` for flows the extension should not take.

## Limits

- Apps that ignore the system proxy and proxy environment variables need Phase 2, or the Settings launcher.
- Fake packets with low TTL / wrong checksum are not implemented.
- QUIC/HTTP3 is not intercepted by PAC. Diagnostics report HTTP/3 separately and only if `curl --version` lists `HTTP3` on the Features line.
- Official Homebrew Cask distribution needs a notarized build. Until then the tap in this repository is the Homebrew path.
