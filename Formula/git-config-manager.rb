class GitConfigManager < Formula
  desc "Switch Git identity profiles per repository"
  homepage "https://github.com/frankittee/Git-Config-Manager"
  version "2.2.1"
  license "MIT"

  on_macos do
    depends_on arch: :arm64

    on_arm do
      url "https://github.com/frankittee/Git-Config-Manager/releases/download/v2.2.1/g-v2.2.1-aarch64-apple-darwin.tar.gz"
      sha256 "db6b5d0bbd71bffd693db728851694010a42ac02444cfbdcfcdd5a84b61e7e5e"
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/frankittee/Git-Config-Manager/releases/download/v2.2.1/g-v2.2.1-aarch64-unknown-linux-musl.tar.gz"
      sha256 "cb9bcf6441953ec21ccb28bf4610157b9cb766a40f4edc8b2350a74391018968"
    else
      url "https://github.com/frankittee/Git-Config-Manager/releases/download/v2.2.1/g-v2.2.1-x86_64-unknown-linux-musl.tar.gz"
      sha256 "7cff12d9745de2954c37a1cce8237e4a385f38501f32010a5fed11a7d72bc0c2"
    end
  end

  def install
    bin.install "g"
  end

  test do
    assert_match "Usage:", shell_output("#{bin}/g --help")
  end
end
