{ lib, ... }:
{
  services.openssh.settings = {
    PasswordAuthentication = lib.mkDefault false;
    PermitRootLogin = lib.mkDefault "prohibit-password";
  };
}