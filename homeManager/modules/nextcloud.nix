{ config, pkgs, ... }:
{
  home.packages = with pkgs; [
    nextcloud-client
    gcr_4
  ];

  # Enable Nextcloud Sync Service
  services.nextcloud-client = {
    enable = true;
    # Optional: Startet den Client minimiert
    startInBackground = true;
  };

  # For Nextcloud-client Account Saving
  services.gnome-keyring = {
    enable = true;
    # components = [ "pkcs11" "secrets" "ssh" ]; # Optional: define components
  };
}
