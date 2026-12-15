{ config, ... }:

{
  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  # Grants realtime scheduling to audio threads without running them as root.
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    # 32-bit ALSA for Steam and Wine; without it Proton games lose audio.
    alsa.support32Bit = true;
    # PulseAudio compatibility socket for apps that do not speak native PipeWire.
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so th>
    # no need to redefine it in your config for now)
    #media-session.enable = true;
  };
}
