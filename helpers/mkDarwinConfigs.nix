{
  paths,
  inputs,
  ...
}:
let
  lib = inputs.nixpkgs.lib;
  splitFullyQualifiedUsername = import ./splitFullyQualifiedUsername.nix;
in
{
  hosts,
  specialArgs,
  ...
}:
hosts
|> lib.filterAttrs (_: hostInfo: builtins.elem "darwin" (hostInfo.tags or [ ]))
|> builtins.mapAttrs (
  hostname: hostInfo:
  let
    allUsers = specialArgs.inventory.users or { };
    hostUsers =
      allUsers
      |> lib.filterAttrs (
        fullyQualifiedUserName: _:
        (splitFullyQualifiedUsername { inherit lib fullyQualifiedUserName; }).hostname == hostname
      )
      |> lib.mapAttrs' (
        fullyQualifiedUserName: userInfo:
        let
          split = splitFullyQualifiedUsername { inherit lib fullyQualifiedUserName; };
          userInfo' = {
            inherit (split) username hostname;
            userid = fullyQualifiedUserName;
          }
          // userInfo;
        in
        lib.nameValuePair split.username {
          inherit (split) username hostname;
          inherit userInfo userInfo';
        }
      );

    mkUserHmModule =
      u:
      let
        inherit (u) username userInfo;
        roleConfigs = if userInfo ? role then [ "${paths.hmRoles}/${userInfo.role}.nix" ] else [ ];
        hmConfigs =
          if !(userInfo ? hmConfig) then
            roleConfigs
          else if builtins.isPath userInfo.hmConfig || builtins.isString userInfo.hmConfig then
            [ userInfo.hmConfig ] ++ roleConfigs
          else
            userInfo.hmConfig.extra ++ roleConfigs ++ [ userInfo.hmConfig.main ];
      in
      {
        imports = hmConfigs;
        home.username = username;
      };

    embeddedHmModules = lib.optionals (hostUsers != { }) [
      inputs.home-manager.darwinModules.home-manager
      {
        home-manager = {
          backupFileExtension = ".bak";
          extraSpecialArgs = specialArgs // {
            isDarwin = true;
            isLinux = false;
            userInfo = (builtins.head (builtins.attrValues hostUsers)).userInfo';
          };
          users = lib.mapAttrs (_: mkUserHmModule) hostUsers;
        };
      }
    ];
  in
  inputs.nix-darwin.lib.darwinSystem {
    system = hostInfo.system or "aarch64-darwin";
    specialArgs = specialArgs // {
      hostInfo = {
        inherit hostname;
        hostid = hostname;
      }
      // hostInfo;
      isDarwin = true;
      isLinux = false;
    };
    modules = [
      (
        { hostInfo, ... }:
        {
          imports =
            let
              roleConfigs = if hostInfo ? role then [ "${paths.osRoles}/${hostInfo.role}.nix" ] else [ ];
              darwinConfigs =
                if !(hostInfo ? darwinConfig) then
                  [ ]
                else if builtins.isPath hostInfo.darwinConfig || builtins.isString hostInfo.darwinConfig then
                  [
                    hostInfo.darwinConfig
                  ]
                else
                  hostInfo.darwinConfig.extra
                  ++ [
                    hostInfo.darwinConfig.main
                  ];
            in
            darwinConfigs ++ roleConfigs;
          config.networking.hostName = hostInfo.hostname;
        }
      )
    ]
    ++ embeddedHmModules;
  }
)
