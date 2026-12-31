_:

{
  # Starts cups and avahi, which advertises printers over mDNS on the LAN.
  services.printing.enable = true;

  # Brother MFC-J1360DW on the LAN, using driverless IPP Everywhere.
  hardware.printers = {
    ensurePrinters = [
      {
        name = "Brother_MFC-J1360DW";
        description = "Brother MFC-J1360DW";
        location = "LAN";
        deviceUri = "ipp://192.168.0.37/ipp/print";
        model = "everywhere";
      }
    ];
    ensureDefaultPrinter = "Brother_MFC-J1360DW";
  };
}
