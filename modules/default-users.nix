{ config, lib, pkgs, ... }:
{
  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.root = {
    isSystemUser = true;
    isNormalUser = false;
    shell = pkgs.bash;
    home = lib.mkDefault "/home/root";
    hashedPassword = "$y$j9T$9L5UcIc5M9nKB8KDPFOTa.$KtaN5eqBjRC7j.ZF96Z.yoAjEAj/JptB4GE0MtMORJB";
    extraGroups = [ "wheel" "networkmanager" ]; # Enable ‘sudo’ for the user.
    openssh.authorizedKeys.keys = [ "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQDLHZIxccz43Y0DuLgwk4ztcpUt+tM8onkEd9y1iXZEfDIRR+twpuf5t1PmhPbHQkZYmIu5yYbHhW6u2wnfsS6c7MekxiDGZKk63EZ7i3DtehuriY2ZlBnsvpnYxoThLSed816bTe9zlux5xOB4Y2IGMU633SUWJbMyjntz7oUcB3Ed7D9iTxsj1553A92PdNfQrWTIrOxgR7qc1iTAxe8r2pjvKL0nmb5CjzRIWWDuxKGXqd6u2YFCAnx4Xgz7wgpP/lx3lQB/43xHRZ44Ig42zanVngc1J825KHs7+FI4/SFzEKranLJ1qzNRlS6ZD6jF6e02P/csqNOrzvt/HKwX7/MY4BLUsZOJ/nYV3gApiA0MQF8NsgALIr4dG0blRYNwenZo6xo7M/aulEDqR+Jqg0SA6is/SW7w//2Aq9eCj8aC3TXYAb4AMX8O8W8wYAmrSny6z/G8bzjsjQCNxgqhTk4Ar3meQKMnzFzlNq9fh2FMG4FNkKDmeIYbD9aCMTk= Drop Tec@Vales-Desktop" ];
  };

  users.users.genei180 = {
    isNormalUser = true;
    home = "/home/genei180";
    hashedPassword = "$y$j9T$9L5UcIc5M9nKB8KDPFOTa.$KtaN5eqBjRC7j.ZF96Z.yoAjEAj/JptB4GE0MtMORJB";
    extraGroups = [ "wheel" "networkmanager" ]; # Enable ‘sudo’ for the user.
    openssh.authorizedKeys.keys = [ "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQDLHZIxccz43Y0DuLgwk4ztcpUt+tM8onkEd9y1iXZEfDIRR+twpuf5t1PmhPbHQkZYmIu5yYbHhW6u2wnfsS6c7MekxiDGZKk63EZ7i3DtehuriY2ZlBnsvpnYxoThLSed816bTe9zlux5xOB4Y2IGMU633SUWJbMyjntz7oUcB3Ed7D9iTxsj1553A92PdNfQrWTIrOxgR7qc1iTAxe8r2pjvKL0nmb5CjzRIWWDuxKGXqd6u2YFCAnx4Xgz7wgpP/lx3lQB/43xHRZ44Ig42zanVngc1J825KHs7+FI4/SFzEKranLJ1qzNRlS6ZD6jF6e02P/csqNOrzvt/HKwX7/MY4BLUsZOJ/nYV3gApiA0MQF8NsgALIr4dG0blRYNwenZo6xo7M/aulEDqR+Jqg0SA6is/SW7w//2Aq9eCj8aC3TXYAb4AMX8O8W8wYAmrSny6z/G8bzjsjQCNxgqhTk4Ar3meQKMnzFzlNq9fh2FMG4FNkKDmeIYbD9aCMTk= Drop Tec@Vales-Desktop" ];
  };
}