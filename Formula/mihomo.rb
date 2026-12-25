class Mihomo < Formula
  desc "Rule-based network tunnel with proxy and TUN support"
  homepage "https://wiki.metacubex.one/"
  license "GPL-3.0-or-later"

  on_macos do
    if Hardware::CPU.arm?
      url "https://github.com/MetaCubeX/mihomo/releases/download/v1.19.36/mihomo-darwin-arm64-v1.19.36.gz"
      sha256 "49ef7ee8877093f645c1c3b233af7846411591fca2c02c95e9626ae558536acb"
    else
      url "https://github.com/MetaCubeX/mihomo/releases/download/v1.19.36/mihomo-darwin-amd64-v1-v1.19.36.gz"
      sha256 "727873a0c8d978bee015dfd2c14d89dac65b8b8e64b4e9af269566d50800d527"
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/MetaCubeX/mihomo/releases/download/v1.19.36/mihomo-linux-arm64-v1.19.36.gz"
      sha256 "8ded8c0519e8c10cecdc0e41f1317e798c47947f7337c91a562600ab3ce60925"
    else
      url "https://github.com/MetaCubeX/mihomo/releases/download/v1.19.36/mihomo-linux-amd64-v1-v1.19.36.gz"
      sha256 "5777e4707c64d3b49767509e052783345353d676df04652c50ac4795526f2f0d"
    end
  end

  def install
    bin.install Dir["mihomo-*"].first => "mihomo"

    return unless OS.mac?

    (libexec/"mihomo-service").write <<~'RUBY'
      #!/usr/bin/ruby
      require "ipaddr"
      require "open3"
      require "socket"
      require "yaml"

      def tun_addresses(path)
        config = YAML.safe_load(File.read(path), aliases: true) || {}
        tun = config["tun"] || {}
        dns = config["dns"] || {}
        return [] unless tun["enable"] == true && dns["enable"] == true
        return [] if tun["dns-mode"] == "disabled"

        # Mihomo keeps the host bits when deriving the TUN address.
        ipv4 = dns["fake-ip-range"].to_s
        prefixes = [ipv4.empty? ? "198.18.0.1/16" : ipv4]
        if config["ipv6"] != false
          prefixes.concat(Array(tun.fetch("inet6-address", ["fdfe:dcba:9876::1/126"])))
        end
        prefixes.map { |prefix| IPAddr.new(prefix.split("/", 2).first) }.uniq
      end

      def ready_servers(addresses)
        interfaces = Socket.getifaddrs.select { |i| i.name.start_with?("utun") && i.addr&.ip? }
        tun = interfaces.find { |i| i.addr.ip_address == addresses.first.to_s }
        return [] unless tun

        active = interfaces.select { |i| i.name == tun.name }.map { |i| i.addr.ip_address }
        servers = addresses.select { |ip| active.include?(ip.to_s) }.map { |ip| ip.succ.to_s }
        servers.each do |ip|
          reply, status = Open3.capture2("/usr/bin/dig", "@#{ip}", ".", "SOA", "+time=1", "+tries=1")
          return [] unless status.success? && reply.include?("status: NOERROR")
        end
        servers
      end

      NETWORKSETUP = "/usr/sbin/networksetup"

      def current_dns(service)
        output, status = Open3.capture2(NETWORKSETUP, "-getdnsservers", service)
        raise "Cannot read DNS for #{service}" unless status.success?
        return ["Empty"] if output.start_with?("There aren't any DNS Servers set on ")

        output.lines.map(&:strip).map { |ip| IPAddr.new(ip).to_s }
      end

      def flush_dns
        system("/usr/bin/dscacheutil", "-flushcache")
        system("/usr/bin/killall", "-HUP", "mDNSResponder")
      end

      addresses = tun_addresses(ARGV.fetch(2))
      exec(*ARGV) if addresses.empty?

      saved = {}
      stopping = false
      %w[TERM INT HUP].each { |signal| trap(signal) { stopping = true } }
      pid = spawn(*ARGV)
      begin
        servers = []
        30.times do
          exit 0 if stopping
          if Process.waitpid(pid, Process::WNOHANG)
            pid = nil
            break
          end
          servers = ready_servers(addresses)
          break unless servers.empty?
          sleep 1
        end
        abort "Mihomo TUN DNS did not become ready" if servers.empty?

        output, status = Open3.capture2(NETWORKSETUP, "-listallnetworkservices")
        abort "Cannot list network services" unless status.success?
        output.lines.drop(1).each do |line|
          exit 0 if stopping
          service = line.chomp
          next if service.empty? || service.start_with?("*")

          previous = current_dns(service)
          next if previous == servers

          saved[service] = previous
          system(NETWORKSETUP, "-setdnsservers", service, *servers) || abort("Cannot set DNS for #{service}")
        end
        flush_dns unless saved.empty?

        until stopping
          if Process.waitpid(pid, Process::WNOHANG)
            pid = nil
            exit($?.exitstatus || 1)
          end
          sleep 0.5
        end
      ensure
        saved.each do |service, previous|
          begin
            next unless current_dns(service) == servers
            warn "Cannot restore DNS for #{service}" unless system(NETWORKSETUP, "-setdnsservers", service, *previous)
          rescue StandardError => e
            warn e.message
          end
        end
        flush_dns unless saved.empty?
        if pid
          Process.kill("TERM", pid)
          Process.wait(pid)
        end
      end
    RUBY
    chmod 0755, libexec/"mihomo-service"
  end

  post_install_steps do
    mkdir_p "mihomo", base: :etc
    mkdir_p "lib/mihomo", base: :var
  end

  def caveats
    message = <<~EOS
      Configuration file: #{etc}/mihomo/config.yaml
      Working directory:  #{var}/lib/mihomo

      Relative paths in the configuration resolve under the working directory.
    EOS
    return message unless OS.mac?

    message + <<~EOS

      When TUN and DNS are enabled, the macOS service updates DNS on enabled
      network services and restores it on exit. Set tun.dns-mode to disabled
      to opt out. Restart the service after changing TUN or DNS settings.
    EOS
  end

  service do
    if OS.mac?
      run [opt_libexec/"mihomo-service", opt_bin/"mihomo", "-f", etc/"mihomo/config.yaml", "-d", var/"lib/mihomo"]
      require_root true
      stop_timeout 60
    else
      run [opt_bin/"mihomo", "-f", etc/"mihomo/config.yaml", "-d", var/"lib/mihomo"]
    end
    run_type :immediate
    keep_alive true
    log_path var/"log/mihomo.log"
    error_log_path var/"log/mihomo.err.log"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/mihomo -v")

    (testpath/"config.yaml").write <<~YAML
      rules:
        - MATCH,DIRECT
    YAML
    command = [bin/"mihomo", "-f", testpath/"config.yaml", "-d", testpath, "-t"]
    command.unshift(libexec/"mihomo-service") if OS.mac?
    system(*command)
  end
end
