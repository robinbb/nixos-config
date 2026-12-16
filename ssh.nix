# SSH and Mosh: key logins only, reachable through Tailscale and from the
# local network, never from the internet.
_:

let
  # The local network on eno1, as assigned by the router's DHCP server.
  lanIPv4 = "192.168.2.0/24";
in
{
  services.openssh = {
    enable = true;
    # The firewall opens port 22 per interface below, not on all interfaces.
    openFirewall = false;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      AllowUsers = [ "robinbb" ];
    };
  };

  # Mosh starts through SSH, then uses UDP ports 60000-61000.
  programs.mosh = {
    enable = true;
    openFirewall = false;
  };

  networking.firewall.interfaces.tailscale0 = {
    allowedTCPPorts = [ 22 ];
    allowedUDPPortRanges = [
      {
        from = 60000;
        to = 61000;
      }
    ];
  };

  # On eno1, accept only senders on the local network: the IPv4 subnet and
  # IPv6 link-local addresses. This keeps SSH closed to the internet even if
  # the router forwards a port or starts assigning public IPv6 addresses.
  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -i eno1 -s ${lanIPv4} -p tcp --dport 22 -j nixos-fw-accept
    iptables -A nixos-fw -i eno1 -s ${lanIPv4} -p udp --dport 60000:61000 -j nixos-fw-accept
    ip6tables -A nixos-fw -i eno1 -s fe80::/10 -p tcp --dport 22 -j nixos-fw-accept
    ip6tables -A nixos-fw -i eno1 -s fe80::/10 -p udp --dport 60000:61000 -j nixos-fw-accept
  '';
}
