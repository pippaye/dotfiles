{ ... }:
{
  virtualisation.docker.enable = true;
  users.users.ashenye.extraGroups = [ "docker" ];

  # Secret files are created directly on lime and must be readable by sing-box:
  # /var/lib/sing-box/ss-password (base64 of 16 random bytes).
  # Shadowsocks-2022 is used instead of VLESS-Reality because it carries no SNI,
  # so airport relays that sniff SNI and rewrite destinations (dialer-proxy
  # chains) cannot hijack the connection.
  services.sing-box = {
    enable = true;
    settings = {
      log = {
        level = "info";
        timestamp = true;
      };

      inbounds = [
        {
          type = "shadowsocks";
          tag = "ss-2022";
          listen = "::";
          listen_port = 38443;
          method = "2022-blake3-aes-128-gcm";
          password = {
            _secret = "/var/lib/sing-box/ss-password";
          };
        }
      ];

      outbounds = [
        {
          type = "direct";
          tag = "direct";
        }
      ];

      route.final = "direct";
    };
  };

  networking.firewall.allowedTCPPorts = [ 38443 ];

  infra.dnsctl = {
    ipv4 = "210.121.44.79";
    domain = "pippaye.top";
    caddyVirtualHosts = {
      bark.extraConfig = "reverse_proxy http://127.0.0.1:33080";
      miniflux.extraConfig = "reverse_proxy http://127.0.0.1:38083";
      "cpa.lime" = {
        dnsRecordExt.proxied = false;
        extraConfig = ''
          reverse_proxy http://127.0.0.1:38001 {
            flush_interval -1
          }
        '';
      };
      dav = {
        extraConfig = ''
          # Ensure COPY and MOVE commands work by rewriting the Destination header to
          # contain only the path, e.g. /test.txt.
          @has_dest header_regexp dest Destination ^https?://[^/]+(/.*)$
          request_header @has_dest Destination {re.dest.1}
          reverse_proxy http://127.0.0.1:36065 {
            flush_interval -1
          }
        '';
      };
    };
  };
}
