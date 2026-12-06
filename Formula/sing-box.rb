class SingBox < Formula
  desc "Universal proxy platform (latest prerelease)"
  homepage "https://sing-box.sagernet.org"
  version "1.15.0-alpha.17"
  license "GPL-3.0-or-later"

  on_macos do
    if Hardware::CPU.arm?
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.17/sing-box-1.15.0-alpha.17-darwin-arm64.tar.gz"
      sha256 "9f34e350b2eb453b4f13381640b73e2940c3405a0da7b9cd25d6c224cbc8a690"
    else
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.17/sing-box-1.15.0-alpha.17-darwin-amd64.tar.gz"
      sha256 "ba3f052fb5b3c5cb0a0b283ce427e9debe842480ec3ef62e8633fdbc217e238b"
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
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.17/sing-box-1.15.0-alpha.17-linux-arm64.tar.gz"
      sha256 "974c5535153c4d590ab093189a00a6928459cd48f1c1bebaee774f93885af883"
    else
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.17/sing-box-1.15.0-alpha.17-linux-amd64.tar.gz"
      sha256 "dfe082f0966eb185aa96c6a1ad4810a16d58483597c1bc80f181d47a6b019061"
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
