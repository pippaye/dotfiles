{
  config,
  lib,
  pkgs,
  meta,
  paths,
  ...
}:
{
  virtualisation.docker.enable = true;
  users.users.ashenye.extraGroups = [ "docker" ];
  services.qbittorrent = {
    enable = true;
    openFirewall = true;
    webuiPort = 38081;
    package = pkgs.qbittorrent-enhanced-nox;
  };
  services.jellyfin = {
    enable = true;
    openFirewall = true;
  };

  systemd.services.qbittorrent.serviceConfig.Slice =
    config.osProfiles.features.tproxy.tproxyBypass.sliceName;

  infra.dnsctl.caddyVirtualHosts = {
    jellyfin.extraConfig = "reverse_proxy http://localhost:38083";
    calibre.extraConfig = "reverse_proxy http://localhost:38084";
    sonarr.extraConfig = "reverse_proxy http://localhost:38085";
  };

  sops.secrets."CF_DNS_TOKEN" = {
    owner = "caddy";
    mode = "0400";
    sopsFile = "${paths.secrets}/api-tokens.yaml";
    restartUnits = [ "caddy.service" ];
  };

  sops.templates."caddy-cloudflare.env" = {
    owner = "caddy";
    mode = "0400";
    content = ''
      CF_API_TOKEN=${config.sops.placeholder.CF_DNS_TOKEN}
    '';
  };

  services.caddy = {
    enable = true;
    package = pkgs.caddy.withPlugins {
      plugins = [ "github.com/caddy-dns/cloudflare@v0.2.4" ];
      hash = "sha256-rpvV/CHi6aqTqJbMtoSDuOUIENkhOdXwbOiXtOkJEmw=";
    };
    email = meta.me.email;
    environmentFile = config.sops.templates."caddy-cloudflare.env".path;
    globalConfig = ''
      acme_dns cloudflare {env.CF_API_TOKEN}
    '';
  };

  networking.firewall.allowedTCPPorts = [
    80
    443
  ];
  networking.firewall.allowedUDPPorts = [
    443
  ];

  # services.calibre-web = {
  #   enable = true;
  #   listen.port = 38084;
  #   options.enableBookUploading = true;
  # };

  services.sonarr = {
    enable = true;
    group = "qbittorrent";
    user = "qbittorrent";
    openFirewall = true;
    settings = {
      server.port = 38085;
    };
  };
}
