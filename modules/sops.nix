{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    sops
    age
    ssh-to-age
  ];

  # Each target must have an age identity capable of decrypting its SOPS files.
  # Provision /etc/ssh/SOPS_SSH_SECRET before enabling this module on a host.
  sops.age.sshKeyPaths = [ "/etc/ssh/SOPS_SSH_SECRET" ];
}
