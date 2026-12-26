# Testing

## Unit

```bash
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
swift test
```

Covers CONNECT/SOCKS parsing, DoH JSON including AAAA, poison IP `195.175.254.2`, separate IPv4/IPv6 poison reports, ClientHello/SNI, Split 2 record lengths, PAC generation, snapshot encode/decode, PAC safety, method selection, enabled network services, per-network and per-host method memory, helper routing, uninstall planning, network-change planning, leftover PAC recovery, curl HTTP/3 feature detection, QUIC classification, combined PAC/HTTP/HTTPS/SOCKS enable, Dock launch environment restore, proxied app launch environment, diagnostic exclusion suggestions, transparent-proxy flow policy, login-item settings decode, and excluded-host relay policy.

## Local integration

The proxy integration test starts a fake TLS server, sends a captured ClientHello through Split 2, and checks that the reassembled handshake matches the original bytes.

## Live checks on the local test environment

These commands do not change system proxy or DNS:

```bash
.build/debug/AppleTunel --serve
curl --proxy http://127.0.0.1:19473 https://example.com
```

Measured on 26 December 2026 in the local test environment, this ISP:

- System DNS returned `195.175.254.2` for a probed HTTPS name.
- Cloudflare DoH returned the real addresses.
- Direct TLS failed with a self-signed certificate.
- Through the local proxy, HTTPS returned 200 and TLS 1.2 completed.
- `https://example.com` worked both directly and through the proxy.
- System auto proxy stayed disabled.
- `/usr/bin/curl --version` Features line did not include HTTP3.

Results vary by ISP. This is not a guarantee for every network.

## System proxy

Enabling AppleTunel changes PAC, HTTP, HTTPS, and SOCKS and needs confirmation plus administrator approval. After turning AppleTunel off:

```bash
networksetup -getautoproxyurl Wi-Fi
networksetup -getwebproxy Wi-Fi
networksetup -getsecurewebproxy Wi-Fi
networksetup -getsocksfirewallproxy Wi-Fi
launchctl getenv HTTPS_PROXY
```

The output should match the snapshot taken before enable. Other enabled services should be checked the same way.
