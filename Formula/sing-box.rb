class SingBox < Formula
  desc "Universal proxy platform (latest prerelease)"
  homepage "https://sing-box.sagernet.org"
  version "1.15.0-alpha.16"
  license "GPL-3.0-or-later"

  on_macos do
    if Hardware::CPU.arm?
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.16/sing-box-1.15.0-alpha.16-darwin-arm64.tar.gz"
      sha256 "3179a3c89360fe93cf5d55032636811c3bb635d06c716fa9ece6c9bc96e5f73d"
    else
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.16/sing-box-1.15.0-alpha.16-darwin-amd64.tar.gz"
      sha256 "ded7f61e286d1c39fae0d7b3d037ebe8c832c56941359da37206a485cbbb3d8a"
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
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.16/sing-box-1.15.0-alpha.16-linux-arm64.tar.gz"
      sha256 "3d33665ad37f8bc5922f436080719ebc2211f81e2c165fb4d72bd2dd3494e2ba"
    else
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.16/sing-box-1.15.0-alpha.16-linux-amd64.tar.gz"
      sha256 "7ffb5ed47ced8f7bf8f082539f4743690bb73985b81d393842dc03cd4f7cf72c"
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
