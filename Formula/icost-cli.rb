class IcostCli < Formula
  desc "Local iCost 4.7.x / 4.8.x ledger CLI with read-only queries and controlled writes"
  homepage "https://github.com/Uiye4096/icost-cli"
  url "https://github.com/Uiye4096/icost-cli/archive/refs/tags/v1.2.4.tar.gz"
  sha256 "1d7dd82ac61fbf1f9dce4f3dca83549fa90f9bf07b98293278f55f97a1e6006b"
  # MITNC-1.0 (MIT + No Claude) is not a standard SPDX identifier.
  license :cannot_represent

  depends_on arch: :arm64
  depends_on :macos
  depends_on "node"
  depends_on "python@3.13"

  resource "icost-realm-writer" do
    on_macos do
      on_arm do
        url "https://github.com/Uiye4096/icost-cli/releases/download/v1.2.4/icost-realm-writer-macos-arm64"
        sha256 "f9f0069feffd23bccec79775fef0772c35fe33895a7135aa0a68264f42d8d28f"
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
      realm_node = libexec/"node_modules/realm/prebuilds/node/realm.node"
      unless realm_node.exist?
        # prebuild-install fetches the native Realm binary from GitHub Releases;
        # retry transient network or rate-limit failures before giving up.
        3.times do |attempt|
          sleep(2 * (attempt + 1)) if attempt.positive?
          system "npm", "rebuild", "realm", "--foreground-scripts"
          break if realm_node.exist?
        end
      end
      odie "Realm native module was not installed; check network access and retry" unless realm_node.exist?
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
      icost-cli requires macOS on Apple Silicon and the iCost app 4.7.x or 4.8.x
      (Realm schema 25101000101 or 26081900101). Other iCost versions are allowed
      read-only when the schema matches; write commands require 4.7.x / 4.8.x or
      ICOST_ALLOW_UNTESTED_APP_VERSION=1. Verify the setup with:
        icost doctor --json
      Check for a newer release with:
        icost update --check --json
      or upgrade through Homebrew with:
        brew update && brew upgrade Uiye4096/tap/icost-cli
      If your iCost version or schema is not supported yet, run icost update
      first; if already on the latest version, report it at
      https://github.com/Uiye4096/icost-cli/issues with your iCost version
      and the icost doctor --json output.
    EOS
  end

  test do
    assert_match "Local iCost queries", shell_output("#{bin}/icost --help")
    assert_match "update", shell_output("#{bin}/icost --help")
    assert_match "backups", shell_output("#{bin}/icost --help")
    assert_match "--embed-request-id", shell_output("#{bin}/icost record add --help")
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
