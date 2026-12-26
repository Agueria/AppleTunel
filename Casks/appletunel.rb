cask "appletunel" do
  version "0.2.0"
  sha256 "REPLACE_AFTER_RELEASE"

  url "https://github.com/Agueria/AppleTunel/releases/download/v#{version}/AppleTunel.zip"
  name "AppleTunel"
  desc "Privacy-minded HTTPS menu bar proxy with DNS-over-HTTPS"
  homepage "https://github.com/Agueria/AppleTunel"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: ">= :sonoma"

  app "AppleTunel.app"

  uninstall quit: "app.appletunel.AppleTunel"

  zap trash: [
    "~/Library/Application Support/AppleTunel",
  ]

  caveats <<~EOS
    AppleTunel is ad-hoc signed until a Developer ID build is published.
    If Gatekeeper blocks the app, right-click AppleTunel.app and choose Open.
    Official Homebrew Cask inclusion requires Apple notarization.
  EOS
end
