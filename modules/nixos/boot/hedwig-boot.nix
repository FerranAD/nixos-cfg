{ lib, ... }:
{
  boot = {
    kernelParams = [ "module_blacklist=brcmfmac" ]; # Disable the onboard Wi-Fi driver.
    initrd.availableKernelModules = [
      "xhci_pci"
      "usbhid"
      "usb_storage"
    ];
    loader = {
      grub.enable = lib.mkDefault false;
      grub.configurationLimit = 5;
      generic-extlinux-compatible.enable = lib.mkDefault true;
    };
  };
}
