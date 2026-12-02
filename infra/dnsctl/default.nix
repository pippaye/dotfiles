{
  lib,
  config,
  options,
  hostInfo,
  ...
}:
let
  inherit (lib)
    hasPrefix
    hasSuffix
    mapAttrs'
    mkDefault
    mkIf
    mkOption
    optionals
    types
    ;

  cfg = config.infra.dnsctl;

  normalizeAddressList =
    value:
    if value == null then
      [ ]
    else if builtins.isList value then
      value
    else
      [ value ];

  ipv4Values = normalizeAddressList cfg.ipv4;
  ipv6Values = normalizeAddressList cfg.ipv6;

  domain = if cfg.domain == null || cfg.domain == "" then null else cfg.domain;
  subdomain = if cfg.subdomain == null || cfg.subdomain == "" then null else cfg.subdomain;
  fqdnDomain =
    if domain == null then
      null
    else if subdomain == null then
      domain
    else
      "${subdomain}.${domain}";

  qualifyRecordName =
    name:
    if subdomain == null then
      name
    else if name == "@" then
      subdomain
    else
      "${name}.${subdomain}";

  hostName = config.networking.hostName;
  hostRecordName = qualifyRecordName hostName;
  hostFqdn = if domain == null then null else "${hostRecordName}.${domain}";

  caddyVirtualHostElemType = options.services.caddy.virtualHosts.type.nestedTypes.elemType;
  caddyVirtualHostSubOptions = builtins.removeAttrs (caddyVirtualHostElemType.getSubOptions [ ]) [
    "_module"
  ];

  caddyVirtualHostType = types.attrsOf (
    types.submodule {
      options = caddyVirtualHostSubOptions // {
        dnsRecordExt = mkOption {
          type = types.attrsOf types.anything;
          default = { };
        };
      };
    }
  );

  toAddressRecords =
    name: extra:
    optionals (ipv4Values != [ ]) [
      (
        {
          inherit name;
          type = "A";
          values = ipv4Values;
        }
        // extra
      )
    ]
    ++ optionals (ipv6Values != [ ]) [
      (
        {
          inherit name;
          type = "AAAA";
          values = ipv6Values;
        }
        // extra
      )
    ];

  toCnameRecord =
    name: value: extra:
    {
      inherit name;
      type = "CNAME";
      values = [ value ];
    }
    // extra;

  hostRecordExtra = {
    proxied = false;
  };

  bindHostnameToIp = cfg.bindHostnameToIp;
  caddyVirtualHostsProxied = cfg.caddyVirtualHostsProxied;
  caddyVirtualHostsUseSSL = cfg.caddyVirtualHostsUseSSL;

  aliasRecordExtra = {
    proxied = false;
  };

  aliasRecords =
    if hostFqdn == null then
      [ ]
    else
      hostInfo.alias or [ ]
      |> builtins.map (alias: toCnameRecord (qualifyRecordName alias) hostFqdn aliasRecordExtra);

  expandVirtualHostName =
    name:
    let
      fqdn =
        if fqdnDomain == null then
          name
        else if name == "@" then
          fqdnDomain
        else
          "${name}.${fqdnDomain}";
    in
    if caddyVirtualHostsUseSSL then fqdn else "http://${fqdn}";

  expandedCaddyVirtualHosts =
    cfg.caddyVirtualHosts
    |> mapAttrs' (
      name: value: {
        name = expandVirtualHostName name;
        value = builtins.removeAttrs value [ "dnsRecordExt" ];
      }
    );

  virtualHostNames = cfg.caddyVirtualHosts |> builtins.attrNames;

  getVirtualHostDnsExt = name: cfg.caddyVirtualHosts.${name}.dnsRecordExt or { };

  virtualHostRecords =
    virtualHostNames
    |> builtins.concatMap (
      name:
      let
        recordExtra = {
          proxied = caddyVirtualHostsProxied;
        }
        // getVirtualHostDnsExt name;
      in
      if domain == null then
        [ ]
      else if name == "@" then
        optionals bindHostnameToIp (toAddressRecords (qualifyRecordName name) recordExtra)
      else if hostFqdn == null then
        toAddressRecords (qualifyRecordName name) recordExtra
      else
        [ (toCnameRecord (qualifyRecordName name) hostFqdn recordExtra) ]
    );

  collectedRecords =
    optionals (bindHostnameToIp && domain != null) (toAddressRecords hostRecordName hostRecordExtra)
    ++ aliasRecords
    ++ virtualHostRecords;

  dnsRecordType = types.submodule {
    freeformType = types.attrsOf types.anything;
    options = {
      name = mkOption {
        type = types.str;
      };
      type = mkOption {
        type = types.str;
      };
      values = mkOption {
        type = types.listOf types.str;
      };
    };
  };
in
{
  options.infra.dnsctl = {
    ipv4 = mkOption {
      type = types.nullOr (types.either types.str (types.listOf types.str));
      default = null;
    };

    ipv6 = mkOption {
      type = types.nullOr (types.either types.str (types.listOf types.str));
      default = null;
    };

    caddyVirtualHosts = mkOption {
      type = caddyVirtualHostType;
      default = { };
    };

    domain = mkOption {
      type = types.nullOr types.str;
      default = null;
    };

    subdomain = mkOption {
      type = types.nullOr types.str;
      default = null;
    };

    bindHostnameToIp = mkOption {
      type = types.bool;
      default = true;
    };

    caddyVirtualHostsProxied = mkOption {
      type = types.bool;
      default = true;
    };

    caddyVirtualHostsUseSSL = mkOption {
      type = types.bool;
      default = true;
    };

    extraRecords = mkOption {
      type = types.listOf dnsRecordType;
      default = [ ];
    };

    records = mkOption {
      type = types.listOf dnsRecordType;
      readOnly = true;
      internal = true;
    };
  };

  config = {
    networking.domain = mkDefault fqdnDomain;

    assertions =
      let
        caddyVirtualHostNames = builtins.attrNames cfg.caddyVirtualHosts;
      in
      optionals (cfg.extraRecords != [ ]) [
        {
          assertion = domain != null;
          message = "infra.dnsctl.extraRecords requires infra.dnsctl.domain to be set";
        }
      ]
      ++ builtins.map (name: {
        assertion = !(hasPrefix "~" name);
        message = "infra.dnsctl.caddyVirtualHosts only accepts '@' or relative names, regex names are not supported: ${name}";
      }) caddyVirtualHostNames
      ++ optionals (domain != null) (
        builtins.map (name: {
          assertion = name == "@" || !(name == domain || hasSuffix ".${domain}" name);
          message = "infra.dnsctl.caddyVirtualHosts must use '@' or relative names, not FQDNs: ${name}";
        }) caddyVirtualHostNames
      );

    services.caddy.virtualHosts = mkIf (cfg.caddyVirtualHosts != { }) expandedCaddyVirtualHosts;
    infra.dnsctl.records = collectedRecords ++ cfg.extraRecords;
  };
}
