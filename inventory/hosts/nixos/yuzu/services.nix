{ ... }:
{
  virtualisation.docker.enable = true;
  users.users.ashenye.extraGroups = [ "docker" ];

  # Secret files are created directly on yuzu and must be readable by sing-box:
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
    ipv4 = "38.246.237.110";
    domain = "pippaye.top";
    caddyVirtualHosts = {
      "magpie-web.yuzu" = {
        dnsRecordExt.proxied = false;
        extraConfig = ''
          reverse_proxy http://127.0.0.1:33430 {
            flush_interval -1
          }
        '';
      };
      "magpie.yuzu" = {
        dnsRecordExt.proxied = false;
        extraConfig = ''
          reverse_proxy http://127.0.0.1:33425 {
            flush_interval -1
          }
        '';
      };
      "cpa.yuzu" = {
        dnsRecordExt.proxied = false;
        extraConfig = ''
          reverse_proxy http://127.0.0.1:38001 {
            flush_interval -1
          }
        '';
      };
    };
  };
}
