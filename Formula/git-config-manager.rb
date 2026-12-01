class GitConfigManager < Formula
  desc "Switch Git identity profiles per repository"
  homepage "https://github.com/frankittee/Git-Config-Manager"
  version "2.1.0"
  license "MIT"

  on_macos do
    depends_on arch: :arm64

    on_arm do
      url "https://github.com/frankittee/Git-Config-Manager/releases/download/v2.1.0/g-v2.1.0-aarch64-apple-darwin.tar.gz"
      sha256 "5760fce1862d9241804cafe9ebd1520bc3bfd8bcf90e4aed4567277213102d69"
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/frankittee/Git-Config-Manager/releases/download/v2.1.0/g-v2.1.0-aarch64-unknown-linux-musl.tar.gz"
      sha256 "640033406dcdc64797a28cafed53ec72e4a5e9eda378ffceeb2c2d1e13c7f574"
    else
      url "https://github.com/frankittee/Git-Config-Manager/releases/download/v2.1.0/g-v2.1.0-x86_64-unknown-linux-musl.tar.gz"
      sha256 "7ebbf4e19ab2d3ee2b9fa23fa21583876780d3c07313a45cab849bd0498583fa"
    end
  end

  def install
    bin.install "g"
  end

  test do
    assert_match "Usage:", shell_output("#{bin}/g --help")
  end
end
