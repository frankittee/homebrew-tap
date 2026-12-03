class GitConfigManager < Formula
  desc "Switch Git identity profiles per repository"
  homepage "https://github.com/frankittee/Git-Config-Manager"
  version "2.2.0"
  license "MIT"

  on_macos do
    depends_on arch: :arm64

    on_arm do
      url "https://github.com/frankittee/Git-Config-Manager/releases/download/v2.2.0/g-v2.2.0-aarch64-apple-darwin.tar.gz"
      sha256 "a66100fa3c394d494fedc29decc2602db8e3faaa656a319071712234c42f8df7"
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/frankittee/Git-Config-Manager/releases/download/v2.2.0/g-v2.2.0-aarch64-unknown-linux-musl.tar.gz"
      sha256 "f088813836a0a6ea70f1bf8d87917802d6e08dabca7add56fb93de49fd86abd8"
    else
      url "https://github.com/frankittee/Git-Config-Manager/releases/download/v2.2.0/g-v2.2.0-x86_64-unknown-linux-musl.tar.gz"
      sha256 "5dd348ac2ab1ef4c64788bcb87aa16421800f30c881e9b9eb2d4ecdfe319f99b"
    end
  end

  def install
    bin.install "g"
  end

  test do
    assert_match "Usage:", shell_output("#{bin}/g --help")
  end
end
