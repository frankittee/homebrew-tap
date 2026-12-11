class SingBox < Formula
  desc "Universal proxy platform (latest prerelease)"
  homepage "https://sing-box.sagernet.org"
  version "1.15.0-alpha.18"
  license "GPL-3.0-or-later"

  on_macos do
    if Hardware::CPU.arm?
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.18/sing-box-1.15.0-alpha.18-darwin-arm64.tar.gz"
      sha256 "85b344a203c5d720ee1fbf3069285d380ee1bd19c42f4a0cebca0657560eaf8d"
    else
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.18/sing-box-1.15.0-alpha.18-darwin-amd64.tar.gz"
      sha256 "d3fc0eb72f1c137c0d9cdb525bd74be24ce6ea41f232884e149669e965e4c009"
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.18/sing-box-1.15.0-alpha.18-linux-arm64.tar.gz"
      sha256 "8f800eebca18a117fc439e94b5be067edb111e210b882abd182ecf7ed2078c06"
    else
      url "https://github.com/SagerNet/sing-box/releases/download/v1.15.0-alpha.18/sing-box-1.15.0-alpha.18-linux-amd64.tar.gz"
      sha256 "d105eb9ecfb32bd08ede405a83519e9665420fda1c3791ac2cbead2ad7f93441"
    end
  end

  def install
    bin.install "sing-box"
    generate_completions_from_executable(bin/"sing-box", shell_parameter_format: :cobra)

    return unless OS.mac?

    (libexec/"sing-box-service").write <<~'SH'
      #!/bin/bash

      # Let sing-box parse comments, trailing commas and merged configuration files.
      config_dir=$(mktemp -d) || exit 1
      trap 'rm -f "$config_dir/config.json"; rmdir "$config_dir"' EXIT
      "$1" merge "$config_dir/config.json" "${@:3}" || exit 1
      dns_addresses=$(/usr/bin/python3 -I -c '
      import ipaddress
      import json
      import re
      import sys

      # sing-box merge normalizes JSON but preserves comments.
      text = sys.stdin.buffer.read().decode("utf-8")
      text = re.sub(
          r"\"(?:\\.|[^\"\\])*\"|//[^\n]*|/\*.*?\*/",
          lambda token: token.group() if token.group().startswith("\"") else "",
          text,
          flags=re.DOTALL,
      )
      config = json.loads(text)

      addresses = []
      for inbound in config.get("inbounds") or []:
          if inbound.get("type") != "tun":
              continue

          dns_mode = inbound.get("dns_mode") or ("hijack" if inbound.get("auto_route") else "disabled")
          if dns_mode == "disabled":
              continue

          dns = inbound.get("dns_address") or []
          if isinstance(dns, str):
              dns = [dns]
          if not dns:
              # Derive the next address after the first one of each family.
              first = {}
              prefixes = inbound.get("address") or []
              if isinstance(prefixes, str):
                  prefixes = [prefixes]
              for prefix in prefixes:
                  ip = ipaddress.ip_address(prefix.split("/", 2)[0])
                  first.setdefault(ip.version, ip)
              dns = [ip + 1 for ip in first.values()]
          if not dns:
              sys.exit("No DNS address found for TUN inbound {!r}".format(inbound.get("tag")))
          addresses += [ipaddress.ip_address(address) for address in dns]

      print("\n".join(str(ip) for ip in dict.fromkeys(addresses)))
      ' < "$config_dir/config.json") || exit 1
      rm -f "$config_dir/config.json"
      rmdir "$config_dir"
      trap - EXIT

      # Without TUN DNS, preserve the original service process and signal handling.
      if [[ -z "$dns_addresses" ]]; then
        exec "$@"
      fi

      dns_servers=()
      while IFS= read -r address; do
        dns_servers+=("$address")
      done <<< "$dns_addresses"
      dns_servers_joined=$(printf '%s\n' "${dns_servers[@]}")

      flush_dns() {
        /usr/bin/dscacheutil -flushcache
        /usr/bin/killall -HUP mDNSResponder || true
      }

      enabled_services=()
      saved_dns=()
      dns_applied=false

      snapshot_and_set_dns() {
        local service current failed=0
        while IFS= read -r service; do
          [[ -z "$service" ]] && continue
          current=$(/usr/sbin/networksetup -getdnsservers "$service" 2>/dev/null) || continue
          if [[ "$current" == "There aren't any DNS Servers set on "* ]] || [[ "$current" == "$dns_servers_joined" ]]; then
            current="Empty"
          fi
          enabled_services+=("$service")
          saved_dns+=("$current")
          /usr/sbin/networksetup -setdnsservers "$service" "${dns_servers[@]}" || failed=1
        done < <(/usr/sbin/networksetup -listallnetworkservices | /usr/bin/sed -n '2,${/^\*/!p;}')
        dns_applied=true
        flush_dns
        return "$failed"
      }

      restore_dns() {
        local i service prev
        local -a args
        for ((i = 0; i < ${#enabled_services[@]}; i++)); do
          service="${enabled_services[$i]}"
          prev="${saved_dns[$i]}"
          if [[ "$prev" == "Empty" ]]; then
            /usr/sbin/networksetup -setdnsservers "$service" Empty || true
          else
            args=()
            while IFS= read -r line; do
              [[ -n "$line" ]] && args+=("$line")
            done <<< "$prev"
            /usr/sbin/networksetup -setdnsservers "$service" "${args[@]}" || true
          fi
        done
        flush_dns
      }

      cleanup() {
        trap '' TERM INT HUP
        kill -TERM "$pid" 2>/dev/null || true
        if [[ "$dns_applied" == true ]]; then
          restore_dns
        fi
        wait "$pid" 2>/dev/null || true
      }

      "$@" &
      pid=$!
      trap cleanup EXIT
      trap 'exit 0' TERM INT HUP

      # Wait for every configured TUN DNS address before changing system DNS.
      ready=false
      for ((attempt = 0; attempt < 30; attempt++)); do
        kill -0 "$pid" 2>/dev/null || break
        ready=true
        for address in "${dns_servers[@]}"; do
          if ! /usr/bin/dig "@$address" . SOA +time=1 +tries=1 >/dev/null 2>&1; then
            ready=false
            break
          fi
        done
        [[ "$ready" == true ]] && break
        sleep 1
      done
      if [[ "$ready" != true ]] || ! kill -0 "$pid" 2>/dev/null; then
        echo "sing-box DNS did not become ready at ${dns_servers[*]}" >&2
        exit 1
      fi

      snapshot_and_set_dns || exit 1
      wait "$pid"
    SH
    chmod 0755, libexec/"sing-box-service"
  end

  post_install_steps do
    mkdir_p "sing-box", base: :etc
    mkdir_p "lib/sing-box", base: :var
  end

  def caveats
    return unless OS.mac?

    <<~EOS
      Configuration file: #{etc}/sing-box/config.json
      Working directory:  #{var}/lib/sing-box

      When TUN DNS is enabled, the macOS service sets DNS on enabled network
      services to the configured or derived TUN DNS addresses after they respond,
      and restores previous DNS settings when stopped.
    EOS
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
    run_type :immediate
    keep_alive true
    log_path var/"log/sing-box.log"
    error_log_path var/"log/sing-box.err.log"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/sing-box version")

    rules = [{ "domain" => "example.com", "ip_cidr" => "192.0.2.0/24" }]
    (testpath/"rules.json").write JSON.generate({ "version" => 2, "rules" => rules })
    system bin/"sing-box", "rule-set", "compile", "rules.json", "--output", "rules.srs"
    assert_equal "SRS", (testpath/"rules.srs").binread(3)

    system "/bin/bash", "-n", libexec/"sing-box-service" if OS.mac?
  end
end
