class GitConfigManager < Formula
  desc "Switch Git identity profiles per repository"
  homepage "https://github.com/frankittee/Git-Config-Manager"
  version "2.0.0"
  license "MIT"

  on_macos do
    depends_on arch: :arm64

    on_arm do
      url "https://github.com/frankittee/Git-Config-Manager/releases/download/v2.0.0/g-v2.0.0-aarch64-apple-darwin.tar.gz"
      sha256 "db801691f7c928bb42746c8a6613616df0e70c16ba0d0cedbbf33e18c511e82d"
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/frankittee/Git-Config-Manager/releases/download/v2.0.0/g-v2.0.0-aarch64-unknown-linux-musl.tar.gz"
      sha256 "0f00429976c6a4592a9bfda8de45c0c2725a3f0d7397ab6fe3ab52f6c92b9f38"
    else
      url "https://github.com/frankittee/Git-Config-Manager/releases/download/v2.0.0/g-v2.0.0-x86_64-unknown-linux-musl.tar.gz"
      sha256 "0244fda60e1d56dde47dbc70cec2618b167eb5b4f699a522e85464f8db645daf"
    end
  end

  def install
    bin.install "g"
  end

  test do
    assert_match "Usage:", shell_output("#{bin}/g --help")
  end
end
