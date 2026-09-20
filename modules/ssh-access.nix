{ lib, ... }:
{
  services.openssh.enable = true;

  networking.firewall.allowedTCPPorts = [
    22 # OpenSSH
  ];

  services.openssh.settings = {
    PasswordAuthentication = lib.mkDefault false;
    PermitRootLogin = lib.mkDefault "prohibit-password";
  };
}