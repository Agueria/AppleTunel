import Foundation

@main
enum AppleTunelProxyMain {
    static func main() {
        #if APPLETUNEL_ENABLE_NE
        TransparentProxyRuntime.start()
        #else
        fputs("AppleTunel Network Extension is disabled until Developer ID and the Network Extension entitlement are available. Phase 1 PAC mode remains the active path.\n", stderr)
        exit(0)
        #endif
    }
}
