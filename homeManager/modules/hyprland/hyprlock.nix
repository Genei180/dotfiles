{ pkgs, ...}: {

  home.packages = with pkgs;
  [ 
    inter # font
  ];
  
  programs.hyprlock = {
    enable = true;
    settings = {

      general = {
        disable_loading_bar = true;
        grace = 0;
        # hide_cursor = true;
        no_fade_in = false;
      };

      # Following Config was Taken Inspiration from Style 4 from: https://github.com/MrVivekRajan/Hyprlock-Styles/tree/main
      # BACKGROUND
      background = [{
          path = "~/.cache/hyprlock/wallpaper";
          blur_passes = 0;
          contrast = 0.8916;
          brightness = 0.8916;
          vibrancy = 0.8916;
          vibrancy_darkness = 0.0;
      }];

      # Profie-Photo
      image = {
          path = "~/.cache/hyprlock/face.jpg";
          border_size = 2;
          border_color = "rgba(216, 222, 233, 0.80)";
          size = 300;
          rounding = -1;
          rotate = 0;
          reload_time = -1;
          position = "0, 200";
          halign = "center";
          valign = "center";
      };

      # NAME
      label = [
          # Time
          {
            text = "cmd[update:1000] echo \"<span>$(date +\"%I:%M\")</span>\"";
            color = "rgba(216, 222, 233, 0.80)";
            font_size = 60;
            font_family = "Inter Bold";
            position = "0, -8";
            halign = "center";
            valign = "center";
          }

          # Day-Month-Date
          {
            text = "cmd[update:1000] echo -e \"$(date +\"%A, %B %d\")\"";
            color = "rgba(216, 222, 233, .80)";
            font_size = 19;
            font_family = "Inter Bold";
            position = "35, -60";
            halign = "center";
            valign = "center";
          }

          # USER-BOX
          {
            size  = "320, 55";
            text = "    $USER";
            color = "rgba(216, 222, 233, 0.80)";
            outline_thickness = 0;
            dots_size = 0.2; # Scale of input-field height, 0.2 - 0.8
            dots_spacing = 0.2; # Scale of dots' absolute size, 0.0 - 1.0
            dots_center = true;
            font_size = 16;
            font_family = "Inter Bold";
            position = "0, -190";
            halign = "center";
            valign = "center";
          }
      ];

      shape = [{
          size = "600, 500";
          color = "rgba(55, 55, 55, 0.5)";
          rounding = 20;
          border_size = 0;
          border_color = "rgba(255, 255, 255, 1)";
          rotate = 0;
          xray = false; # if true, make a "hole" in the background (rectangle of specified size, no rotation)

          position = "0, -90";
          halign = "center";
          valign = "center";
      }];

      # INPUT FIELD
      input-field = [{
          size = "320, 55";
          outline_thickness = 0;
          dots_size = 0.2; # Scale of input-field height, 0.2 - 0.8
          dots_spacing = 0.2; # Scale of dots' absolute size, 0.0 - 1.0
          dots_center = true;
          outer_color = "rgba(255, 255, 255, 0)";
          inner_color = "rgba(255, 255, 255, 0.1)";
          font_color = "rgb(200, 200, 200)";
          fade_on_empty = false;
          font_family = "Inter Bold";
          placeholder_text = "<i><span foreground=\"##ffffff99\">🔒  Enter Pass</span></i>";
          hide_input = false;
          position = "0, -268";
          halign = "center";
          valign = "center";
      }];
    };
  };
}
