{ config, lib, pkgs, ... }:
{
  sops.secrets.authorized_keys = {
    sopsFile = ../secrets/ssh.yaml;
    mode = "0400";
  };
  sops.secrets.root_password_hash.sopsFile = ../secrets/users.yaml;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.root = {
    isSystemUser = true;
    isNormalUser = false;
    shell = pkgs.bash;
    home = lib.mkDefault "/home/root";
    hashedPasswordFile = config.sops.secrets.root_password_hash.path;
    extraGroups = [ "wheel" "networkmanager" ]; # Enable ‘sudo’ for the user.
  };

  users.users.vale = {
    isNormalUser = true;
    description = "Vale";
    initialPassword = "0815";
    extraGroups = [ "wheel" "networkmanager" ];
  };

  systemd.services.sops-authorized-keys = {
    description = "Install SOPS-managed SSH authorized keys";
    after = [ "sops-nix.service" ];
    before = [ "sshd.service" ];
    wantedBy = [ "multi-user.target" ];

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };

    script = ''
      install -d -m 0700 ${config.users.users.root.home}/.ssh /home/vale/.ssh
      install -m 0600 ${config.sops.secrets.authorized_keys.path} ${config.users.users.root.home}/.ssh/authorized_keys
      install -m 0600 ${config.sops.secrets.authorized_keys.path} /home/vale/.ssh/authorized_keys
      chown -R root:root ${config.users.users.root.home}/.ssh
      chown -R vale:users /home/vale/.ssh
    '';
  };

  # Start SSH only after the SOPS secret has been copied to the homes that
  # OpenSSH checks. Keep this dependency explicit: requiredBy on the helper
  # service alone did not produce an sshd Requires= dependency in the built
  # system closure.
  systemd.services.sshd = {
    requires = [ "sops-authorized-keys.service" ];
    after = [ "sops-authorized-keys.service" ];
  };

}
