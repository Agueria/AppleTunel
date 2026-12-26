import Foundation

@main
enum AppleTunelProxyMain {
    static func main() {
        if Bundle.main.bundleURL.pathExtension == "systemextension" {
            TransparentProxyRuntime.start()
        } else {
            fputs("AppleTunel Network Extension is packaged, but this CLI stub stays idle until the system extension is activated with Developer ID and the Network Extension entitlement.\n", stderr)
            exit(0)
        }
    }
}
