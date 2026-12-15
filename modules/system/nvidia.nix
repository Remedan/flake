{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption mkEnableOption types;
  cfg = config.systemModules.nvidia;
in
{
  options.systemModules.nvidia = {
    enable = mkEnableOption "Nvidia";
  };

  config = lib.mkIf cfg.enable {
    hardware.graphics = {
      enable = true;
      enable32Bit = true;
    };
    services.xserver.videoDrivers = [ "nvidia" ];
    hardware.nvidia = {
      open = true;
      powerManagement.enable = true;
      # The 620 series crashes the kernel in btreeUnlink after a failed DMA
      # mapping insert, freezing the system (seen with WoW under Proton):
      # https://github.com/NVIDIA/open-gpu-kernel-modules/issues/1540
      # Pinned to 615.78.08, the last release before that code path.
      # Drop this once a release includes the fix (PR #1542).
      package = config.boot.kernelPackages.nvidiaPackages.mkDriver {
        version = "615.78.08";
        sha256_64bit = "sha256-Pj9t3cLudnoIGFMAr3vjyyhuznZpjS3eNSRZl4LQf/4=";
        openSha256 = "sha256-HBINiOjL0ZJLIAJeNIBYHBnwgUXtNwPPtnFpAI1YwF4=";
        settingsSha256 = "sha256-inDRpG02sdDgHmlqgu/DsgK8OFdOt1fZIYyXdhlGC/c=";
        persistencedSha256 = "sha256-RzeR6Ldct6MUxjnXRyThdh5Y3jjMehTVg85MtwuWNX4=";
      };
    };
    # Let libvirt VMs use the GPU for OpenGL (Spice GL / virgl).
    virtualisation.libvirtd.qemu.verbatimConfig = ''
      namespaces = []
      cgroup_device_acl = [
        "/dev/null", "/dev/full", "/dev/zero",
        "/dev/random", "/dev/urandom",
        "/dev/ptmx", "/dev/kvm", "/dev/userfaultfd",
        "/dev/nvidiactl", "/dev/nvidia0", "/dev/nvidia-modeset",
        "/dev/nvidia-uvm", "/dev/nvidia-uvm-tools"
      ]
    '';
    # Enable cuda for packages that benefit from it
    services.ollama.package = pkgs.ollama-cuda;
    # nixpkgs.overlays = [
    #   (final: prev: { blender = prev.blender.override { cudaSupport = true; }; })
    # ];
  };
}
