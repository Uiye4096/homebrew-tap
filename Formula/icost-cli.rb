class IcostCli < Formula
  desc "Local iCost 4.7.x ledger CLI with read-only queries and controlled writes"
  homepage "https://github.com/Uiye4096/icost-cli"
  url "https://github.com/Uiye4096/icost-cli/archive/refs/tags/v1.0.8.tar.gz"
  sha256 "90b51be75aeadcfa1b0ec9cb535f8c92e5f7d0c80abb90ec04b6747fba91426f"
  # MITNC-1.0 (MIT + No Claude) is not a standard SPDX identifier.
  license :cannot_represent

  depends_on arch: :arm64
  depends_on :macos
  depends_on "node"
  depends_on "python@3.13"

  resource "icost-realm-writer" do
    on_macos do
      on_arm do
        url "https://github.com/Uiye4096/icost-cli/releases/download/v1.0.8/icost-realm-writer-macos-arm64"
        sha256 "11584df5dd30857db1e52ec54c770ce3db29049203851ed07b5c37127d761cfe"
      end
    end
  end

  def install
    libexec.install Dir["*"]

    ENV["REALM_DISABLE_ANALYTICS"] = "1"
    ENV["npm_config_cache"] = (buildpath/".npm-cache").to_s
    ENV["npm_config_update_notifier"] = "false"

    cd libexec do
      system "npm", "ci", "--omit=dev", "--no-audit", "--no-fund"
    end

    resource("icost-realm-writer").stage do
      (libexec/"bin").install "icost-realm-writer-macos-arm64" => "icost-realm-writer"
    end
    chmod 0755, libexec/"bin/icost-realm-writer"

    node_bin = formula_opt_bin("node")
    python_bin = formula_opt_libexec("python@3.13")/"bin"
    env = {
      PATH: "#{node_bin}:#{python_bin}:$PATH",
    }
    (bin/"icost").write_env_script libexec/"bin/icost", env
  end

  def caveats
    <<~EOS
      icost-cli requires macOS on Apple Silicon and the iCost app 4.7.x
      (Realm schema 25101000101). Newer iCost versions are allowed read-only
      when the schema still matches; write commands require 4.7.x or
      ICOST_ALLOW_UNTESTED_APP_VERSION=1. Verify the setup with:
        icost doctor --json
      If your iCost version or schema is not supported yet, report it at
      https://github.com/Uiye4096/icost-cli/issues with your iCost version
      and the icost doctor --json output.
    EOS
  end

  test do
    assert_match "Local iCost queries", shell_output("#{bin}/icost --help")
    assert_predicate libexec/"bin/icost-realm-writer", :executable?
    system formula_opt_bin("node")/"node", "-e",
           "require('#{libexec}/node_modules/realm'); process.exit(0)"

    # The wrapper must find its own Python 3.13 and Node even from a minimal PATH.
    doctor = shell_output("env -i HOME=#{Dir.home} PATH=/usr/bin:/bin:/usr/sbin:/sbin " \
                          "#{bin}/icost doctor --json || true")
    assert_match '"apiVersion": 2', doctor
    refute_match "file_digest", doctor
  end
end
