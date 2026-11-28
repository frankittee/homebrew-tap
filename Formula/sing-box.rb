class SingBox < Formula
  desc "Universal proxy platform (latest prerelease)"
  homepage "https://sing-box.sagernet.org"
  version "1.15.0-alpha.15"
  license "GPL-3.0-or-later"

  on_macos do
    if Hardware::CPU.arm?
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.15/sing-box-1.15.0-alpha.15-darwin-arm64.tar.gz"
      sha256 "0bc643c6ffab6089ece7e157cbb192e14b5c12c18ed42c3f4175c4c4e99e6e26"
    else
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.15/sing-box-1.15.0-alpha.15-darwin-amd64.tar.gz"
      sha256 "f92ee7cb8e22d3da2e50a90c3f76782566ecaf3ec71ae725f2f2dc5442d52b6e"
    end

    resource "sing-box-service" do
      url "https://raw.githubusercontent.com/frankittee/homebrew-tap/main/scripts/sing-box-service.sh",
          using: :nounzip
      version "1"
      sha256 "c9fb3c8113b04694002b1a33fa5b8900cefc8e9569e74b7c88b198cb3c6ba90d"
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.15/sing-box-1.15.0-alpha.15-linux-arm64.tar.gz"
      sha256 "fc2492646b9829ea7459e8b7cabd51015e8b0782f965c13ec7433c8dcddf56ca"
    else
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.15/sing-box-1.15.0-alpha.15-linux-amd64.tar.gz"
      sha256 "bd190adf2d1c3a3a77a1e4859bbda7768149ff4dadc2ce6c0c7d2b474d955fbf"
    end
  end

  def install
    bin.install "sing-box"

    return unless OS.mac?

    resource("sing-box-service").stage do
      libexec.install "sing-box-service.sh" => "sing-box-service"
    end
    chmod 0755, libexec/"sing-box-service"
  end

  def caveats
    on_macos do
      <<~EOS
        With TUN DNS enabled, the service sets DNS on all network services to
        the configured or derived TUN DNS addresses after they respond.
        Stopping the TUN service clears manual DNS settings on all network services.
      EOS
    end
  end

  service do
    if OS.mac?
      run [opt_libexec/"sing-box-service", opt_bin/"sing-box", "run",
           "--config", etc/"sing-box/config.json", "--directory", var/"lib/sing-box"]
      require_root true
      stop_timeout 60
    else
      run [opt_bin/"sing-box", "run", "--config", etc/"sing-box/config.json",
           "--directory", var/"lib/sing-box"]
    end
    keep_alive true
    log_path var/"log/sing-box.log"
    error_log_path var/"log/sing-box.err.log"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/sing-box version")
  end
end
