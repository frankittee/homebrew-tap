class SingBox < Formula
  desc "Universal proxy platform (latest prerelease)"
  homepage "https://sing-box.sagernet.org"
  version "1.15.0-alpha.14"
  license "GPL-3.0-or-later"

  on_macos do
    if Hardware::CPU.arm?
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.14/sing-box-1.15.0-alpha.14-darwin-arm64.tar.gz"
      sha256 "04924569d0a45d1efa86cebc76602d6f339093cac72fef47e57f7e5ecf1d2c99"
    else
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.14/sing-box-1.15.0-alpha.14-darwin-amd64.tar.gz"
      sha256 "a4e8d2cc43071a04f910851d89b5fd0e13fdc16b64007ba3bab9449d3b8c4993"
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
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.14/sing-box-1.15.0-alpha.14-linux-arm64.tar.gz"
      sha256 "517c99b7100852854998f42fc5ec54c5b6f967368572c5d6e24136234c0d7dd0"
    else
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.14/sing-box-1.15.0-alpha.14-linux-amd64.tar.gz"
      sha256 "db1e1982244a71af478d59c3194de4447c630c54f6a1308df3f5ba7b5b04b6c8"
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
