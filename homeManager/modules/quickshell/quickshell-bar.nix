{ inputs, config, pkgs, lib, ... }:

let
  quickshellDir = "${config.home.homeDirectory}/.config/quickshell";

  # Define the specific package you need
  qtPositioningPackage = pkgs.qt6.qtpositioning;

  # Define the specific subdirectory where the QML modules live
  qmlDir = "/lib/qt-6/qml";

  # Use lib.makeSearchPath to generate the correct path(s)
  # This function constructs a colon-separated path string 
  # e.g., "/nix/store/HASH-qt6.../lib/qt-6/qml"
  generatedQmlPath = lib.makeSearchPath "share" qmlDir [ qtPositioningPackage ];

in
{

  # make fonts usable for apps
  fonts.fontconfig.enable = true;

  home.packages = with pkgs; [
    inputs.quickshell.packages.${pkgs.stdenv.hostPlatform.system}.default
    qt6.qtbase
    qt6.qtdeclarative
    qt6.qtmultimedia
    qt6.qtpositioning
    qt6.qt5compat
    dbus
    networkmanager
    upower
    material-symbols
  ];

 # home.sessionVariables = {
    # Append the dynamically generated path to the existing QML_IMPORT_PATH
 #   QML_IMPORT_PATH = "${config.home.sessionVariables.QML_IMPORT_PATH}:${generatedQmlPath}";
 # };

  home.file = {
    "${quickshellDir}/bar.qml".text = ''
    import Quickshell // for PanelWindow
    import QtQuick // for Text

    PanelWindow {
      anchors {
        top: true
        left: true
        right: true
      }

      implicitHeight: 30

      Text {
        // center the bar in its parent component (the window)
        anchors.centerIn: parent

        text: "hello world"
      }
    }
    '';
  };

  # home.file.".config/autostart/quickshell.desktop".text = ''
    # [Desktop Entry]
    # Type=Application
    # Exec=${pkgs.quickshell}/bin/quickshell --qml ${quickshellDir}/Main.qml
    # Hidden=false
    # NoDisplay=false
    # X-GNOME-Autostart-enabled=true
    # Name=Quickshell Bar
  # '';
}

