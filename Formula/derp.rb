# The tap lives in this repository:
#   brew tap mlogan/derp https://github.com/mlogan/derp
#   brew install mlogan/derp/derp            # the latest release
#   brew install --HEAD mlogan/derp/derp     # main
# scripts/release.sh updates url and sha256, and scripts/bottle.sh adds the
# bottle, so that installs need no Rust toolchain.
class Derp < Formula
  desc "Deterministic execution and replay of arm64 macOS programs"
  homepage "https://github.com/mlogan/derp"
  url "https://github.com/mlogan/derp/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "8e141db51950b94b26caea0ca6992ef97dc8441bb306af282b8f3738f1c65940"
  head "https://github.com/mlogan/derp.git", branch: "main"

  bottle do
    root_url "https://github.com/mlogan/derp/releases/download/v0.1.0"
    rebuild 1
    sha256 cellar: :any, arm64_tahoe: "531f2e5e205d573fb19d33ea545795d3b4a426fb1ed4023b924dcf520278ddb9"
  end

  depends_on "rust" => :build
  depends_on arch: :arm64
  depends_on :macos

  def install
    system "cargo", "build", "--release", "--locked", "--workspace"
    # derp loads the supervisor dylib from its own directory, so both go to
    # libexec and only derp is linked into bin.
    libexec.install "target/release/derp", "target/release/librewrite_supervisor.dylib"
    bin.install_symlink libexec/"derp"
  end

  test do
    assert_match "derp ", shell_output("#{bin}/derp --version")
  end
end
