{
  mkKdeDerivation,
  lib,
  fetchgit,
  pkg-config,
  ki18n,
  kdeclarative,
  kcmutils,
  knotifications,
  kio,
  kwayland,
  kwindowsystem,
  plasma-workspace,
  qtmultimedia,
}:

mkKdeDerivation {
  pname = "plasma-bigscreen";
  version = "unstable-2025-07-25";

  src = fetchgit {
    url = "https://invent.kde.org/plasma/plasma-bigscreen.git";
    rev = "37dcff3aa008256f0c2260fbf66e4382d0391ac4";
    hash = "sha256-Xzp9OuR5UOPi0NWJIXP4l4ys73vcqOj/iVmcA/bIlDw=";
  };

  extraNativeBuildInputs = [ pkg-config ];

  buildInputs = [
    ki18n
    kdeclarative
    kcmutils
    knotifications
    kio
    kwayland
    kwindowsystem
    plasma-workspace
    qtmultimedia
  ];

  postPatch = ''
    substituteInPlace bin/plasma-bigscreen-wayland.in \
      --replace @KDE_INSTALL_FULL_LIBEXECDIR@ "${plasma-workspace}/libexec"

    # SDDM executes session packages without adding their bin directory to
    # PATH. The upstream launcher sources this helper by bare name, which
    # makes it exit before starting Plasma Bigscreen. Embed its store path.
    substituteInPlace bin/plasma-bigscreen-wayland.in \
      --replace-fail '. plasma-bigscreen-common-env' \
        ". $out/bin/plasma-bigscreen-common-env"

    # The development snapshot renamed Milou.ResultsView to ResultsListView,
    # but this host's Plasma 6.6.6 runtime still exports ResultsView. The 6.6
    # Bigscreen release line uses ResultsView as well.
    substituteInPlace containments/homescreen/package/contents/ui/launcher/search/SearchListView.qml \
      --replace-fail 'Milou.ResultsListView' 'Milou.ResultsView' \
      --replace-fail 'ResultsListView' 'ResultsView'

    # This unreleased Bigscreen snapshot was packaged after the Plasma 6.6
    # branch. Build it against the host's pinned plasma-workspace version.
    substituteInPlace CMakeLists.txt \
      --replace-fail 'set(PROJECT_VERSION "6.4.80")' 'set(PROJECT_VERSION "${plasma-workspace.version}")'

    # This is an appliance-style TV shell, not a general desktop launcher.
    # Only declaratively managed tvos-*.desktop entries belong in its app grid.
    substituteInPlace containments/homescreen/plugin/applicationlistmodel.cpp \
      --replace-fail 'QStringList blacklist = blgroup.readEntry("blacklist", QStringList());' 'QStringList blacklist = blgroup.readEntry("blacklist", QStringList());
    const QStringList allowedDesktopEntries = {
        QStringLiteral("tvos-settings"),
        QStringLiteral("tvos-system-monitor"),
        QStringLiteral("tvos-kde-connect"),
        QStringLiteral("tvos-firefox"),
        QStringLiteral("tvos-spotify-connect"),
        QStringLiteral("tvos-youtube"),
        QStringLiteral("tvos-prime-video"),
        QStringLiteral("tvos-shell"),
    };' \
      --replace-fail 'if (service->isApplication() && !blacklist.contains(service->desktopEntryName()) && service->showOnCurrentPlatform()' 'if (service->isApplication() && allowedDesktopEntries.contains(service->desktopEntryName()) && !blacklist.contains(service->desktopEntryName()) && service->showOnCurrentPlatform()'

    # Plasma 6.6's Bigscreen DBus object does not implement this method. The
    # snapshot indexed the empty reply unconditionally, crashing plasmashell
    # when the Bigscreen Settings KCM was loaded.
    substituteInPlace kcms/bigscreen-settings/bigscreensettings.cpp \
      --replace-fail 'return responseArg.at(0).toBool();' 'return !responseArg.isEmpty() && responseArg.constFirst().toBool();'

    # Plasma 6.6 renamed the ImageBackend wallpaper-model roles. Bigscreen's
    # older selector writes the removed `path` role, which is empty and makes
    # org.kde.image fall back to Plasma's default wallpaper. `source` is the
    # actual file URL and is compatible with this Bigscreen QML runtime; the
    # newer `preview` provider URL is not, so render `source` directly for
    # thumbnails as well.
    substituteInPlace shell/contents/configuration/ContainmentConfiguration.qml \
      --replace-fail 'configDialog.wallpaperConfiguration["Image"] == model.path' 'configDialog.wallpaperConfiguration["Image"] == model.source' \
      --replace-fail 'Addons.QPixmapItem {' 'Image {' \
      --replace-fail 'visible: model.screenshot != null' 'source: model.source' \
      --replace-fail 'pixmap: model.screenshot' 'asynchronous: true
                        visible: status === Image.Ready' \
      --replace-fail 'configDialog.wallpaperConfiguration["Image"] = model.path;' 'configDialog.wallpaperConfiguration["Image"] = model.source;'

  '';

  preFixup = ''
    wrapQtApp $out/bin/plasma-bigscreen-wayland
  '';

  # Bigscreen's private QML module is installed in the same output, but the
  # generic post-install qmllint hook cannot resolve it from its isolated
  # import path. Upstream Nixpkgs disables this lint check for Bigscreen.
  dontQmlLint = true;

  passthru.providedSessions = [ "plasma-bigscreen-wayland" ];

  meta = {
    description = "Plasma shell for TVs";
    license = lib.licenses.gpl2Plus;
    platforms = lib.platforms.linux;
  };
}