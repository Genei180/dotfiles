{ pkgs, ... }:

let
  printerName = "Epson_ET_3850";
  # Resolve the printer through mDNS instead of its DHCP-assigned IP address.
  # The printer advertises this mDNS hostname as EPSON ET-3850 Series.
  printerHost = "EPSON36856B.local";
in
{
  # Enable CUPS printing and the Epson driver package.
  services.printing = {
    enable = true;
    drivers = with pkgs; [
      cups-filters
      cups-browsed
      epson-escpr2
    ];
  };

  # Enable mDNS/Bonjour so the printer's .local hostname and discovery work.
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };

  hardware.printers = {
    ensureDefaultPrinter = printerName;
    ensurePrinters = [
      {
        name = printerName;
        location = "Home";
        deviceUri = "ipp://${printerHost}/ipp/print";
        model = "everywhere";
      }
    ];
  };
}
