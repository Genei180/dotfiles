{ config, lib, pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    sops
    age
  ];

  sops.age.sshKeyPaths = [ "/etc/ssh/SOPS_SSH_SECRET" ];
  sops.defaultSopsFile = ./../secrets/secrets.yaml;
}
