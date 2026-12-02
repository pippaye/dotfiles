{
  lib,
  hostInfo ? { },
  ...
}:
let
  isOversea = builtins.elem "oversea" (hostInfo.tags or [ ]);
in
{
  networking = {
    nftables.enable = lib.mkDefault true;
    firewall.enable = lib.mkDefault true;
    useNetworkd = true;
  };
  systemd.network.enable = true;

  services.resolved.enable = lib.mkDefault true;

  services.timesyncd = {
    enable = lib.mkDefault true;
    servers = lib.mkIf (!isOversea) [
      "ntp.aliyun.com"
      "ntp.tencent.com"
      "ntp.ntsc.ac.cn"
    ];
  };

  services.openssh = {
    enable = lib.mkDefault true;
    settings = {
      PermitRootLogin = lib.mkDefault "no";
      PasswordAuthentication = lib.mkDefault false; # Disable password authentication for security
      PubkeyAuthentication = "yes"; # Enable public key authentication
      ChallengeResponseAuthentication = "no"; # Disable challenge-response authentication
    };
    ports = lib.mkDefault [ 2222 ];
  };
}
