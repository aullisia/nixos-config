{ den, ... }:
{
  den.aspects.networking.nixos = {
    networking = {
      nftables.enable = true;
      enableIPv6 = true;
      firewall = {
        enable = true;
        # allowedTCPPortRanges = [
        #   { from = 1714; to = 1764; }
        # ];
        # allowedUDPPortRanges = [
        #   { from = 1714; to = 1764; }
        # ];
      };
      networkmanager = {
        enable = true;
      };
    };

    services.resolved = {
      enable = true;
      settings.Resolve = {
        DNS = [
          "9.9.9.9#dns.quad9.net"
          "149.112.112.112#dns.quad9.net"
          "2620:fe::fe#dns.quad9.net"
          "2620:fe::9#dns.quad9.net"
          "185.222.222.222#dot.sb"
          "45.11.45.11#dot.sb"
          "2a09::#dot.sb"
          "2a11::#dot.sb"
        ];
        DNSOverTLS = "true";
        Domains = [ "~." ];
        FallbackDNS = "";
        DNSSEC = "true"; # DNSSEC = "allow-downgrade"; if issues
      };
    };

    systemd.network.wait-online.enable = false;
  };
}