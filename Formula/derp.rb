# The tap lives in this repository:
#   brew tap mlogan/derp https://github.com/mlogan/derp
#   brew install --HEAD mlogan/derp/derp
class Derp < Formula
  desc "Deterministic execution and replay of arm64 macOS programs"
  homepage "https://github.com/mlogan/derp"
  head "https://github.com/mlogan/derp.git", branch: "main"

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
