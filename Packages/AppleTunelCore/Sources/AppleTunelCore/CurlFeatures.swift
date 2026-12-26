import Foundation

public enum CurlFeatures {
    public static func supportsHTTP3(versionOutput: String) -> Bool {
        for line in versionOutput.split(whereSeparator: \.isNewline) {
            let text = line.trimmingCharacters(in: .whitespaces)
            guard text.hasPrefix("Features:") else { continue }
            let features = text.dropFirst("Features:".count)
                .split(whereSeparator: \.isWhitespace)
                .map(String.init)
            return features.contains("HTTP3")
        }
        return false
    }
}
