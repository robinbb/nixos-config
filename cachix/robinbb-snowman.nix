{
  nix = {
    settings.substituters = [ "https://robinbb-snowman.cachix.org" ];
    settings.trusted-public-keys = [
      "robinbb-snowman.cachix.org-1:6++IkYntCDTsm5HznkaRwSTc+xUuhxR4eHh0YOyF7WY="
    ];
  };
}
