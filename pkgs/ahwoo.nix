{
  lib,
  stdenv,
  fetchurl,
  patchelf,
  coreutils,
  findutils,
  inotify-tools,
  gtk3,
  glib,
  nss,
  nspr,
  dbus,
  atk,
  at-spi2-atk,
  at-spi2-core,
  cups,
  libdrm,
  mesa,
  libxkbcommon,
  alsa-lib,
  libGL,
  libX11,
  libXcursor,
  libXi,
  libXrandr,
  libXrender,
  libXfixes,
  libXext,
  libxcb,
  zlib,
  expat,
  openssl,
  fontconfig,
  libICE,
  libSM,
  vulkan-loader,
  wayland,
}:

stdenv.mkDerivation rec {
  pname = "ahwoo";
  version = "2026.10.17.1348";

  src = fetchurl {
    url = "https://neutrino.ahwoo.com/download/linux";
    hash = "sha256-YqTQdWCuUEQ5/Oz8lEDqVNMrUcY5X+tg5m5xxGqkyas=";
  };

  nativeBuildInputs = [
    patchelf
  ];

  libs = [
    openssl
    stdenv.cc.cc.lib
    gtk3
    glib
    nss
    nspr
    dbus
    atk
    at-spi2-atk
    at-spi2-core
    cups
    libdrm
    mesa
    libxkbcommon
    alsa-lib
    libGL
    libX11
    libXcursor
    libXi
    libXrandr
    libXrender
    libXfixes
    libXext
    libxcb
    zlib
    expat
    fontconfig
    libICE
    libSM
    vulkan-loader
    wayland
  ];

  buildInputs = libs;

  dontBuild = true;
  dontStrip = true;

  unpackPhase = ''
    runHook preUnpack
    mkdir source
    tar -xzf $src -C source --strip-components=1
    cd source
    runHook postUnpack
  '';

  postFixup = ''
    find $out/lib/ahwoo -type f -name '*.so*' -print0 |
      while IFS= read -r -d "" libfile; do
        patchelf --set-rpath "${lib.makeLibraryPath libs}" "$libfile" || true
      done

    for binary in \
      $out/lib/ahwoo/ahwoo \
      $out/lib/ahwoo/Service/ahwoo_service \
      $out/lib/ahwoo/libexec/ahwoo_tarball_update_applier
    do
      patchelf \
        --set-interpreter "$(cat ${stdenv.cc}/nix-support/dynamic-linker)" \
        --set-rpath "${lib.makeLibraryPath libs}" \
        "$binary"
    done
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/ahwoo
    cp -r . $out/lib/ahwoo/

    mkdir -p $out/bin $out/share/applications

    cat > $out/bin/ahwoo <<'EOF'
    #!${stdenv.shell}
    set -eu

    patchelf_bin="${patchelf}/bin/patchelf"
    linker="$(cat ${stdenv.cc}/nix-support/dynamic-linker)"
    libs="${lib.makeLibraryPath libs}"
    marker="''${libs%%:*}"

    script_dir="$(CDPATH= cd -- "$(${coreutils}/bin/dirname -- "$0")" && pwd -P)"
    source_dir="$(${coreutils}/bin/dirname -- "$script_dir")/lib/ahwoo"
    state_root="''${XDG_STATE_HOME:-$HOME/.local/state}/ahwoo"
    install_dir="$state_root/install"
    version_file="$state_root/version"

    needs_copy=0
    if [ ! -x "$install_dir/ahwoo" ]; then
      needs_copy=1
    elif [ -f "$version_file" ]; then
      installed_version="$(cat "$version_file")"
      newer="$(${coreutils}/bin/sort -V <<EOF2
    $installed_version
    ${version}
    EOF2
    )"
      if [ "$newer" = "${version}" ] && [ "$installed_version" != "${version}" ]; then
        needs_copy=1
      fi
    fi

    if [ "$needs_copy" -eq 1 ]; then
      rm -rf -- "$install_dir"
      mkdir -p "$state_root"
      cp -a -- "$source_dir" "$install_dir"
      ${coreutils}/bin/chmod -R u+rwX "$install_dir"
      printf '%s\n' "${version}" > "$version_file"
    fi

    patch_rpath() {
      file="$1"
      current="$("$patchelf_bin" --print-rpath "$file" 2>/dev/null)" || return 0
      case "$current" in
        *"$marker"*) return 0 ;;
      esac
      "$patchelf_bin" --force-rpath --add-rpath "$libs" "$file" 2>/dev/null || true
    }

    patch_applier() {
      applier="$1"
      [ -f "$applier" ] || return 0
      case "$applier" in
        *.real) return 0 ;;
      esac
      [ "$(${coreutils}/bin/stat -c %s "$applier")" -gt 1000000 ] || return 0
      ${coreutils}/bin/mv -f -- "$applier" "$applier.real"
      ${coreutils}/bin/cat > "$applier" <<'EOS'
    #!${stdenv.shell}
    real="$0.real"
    linker="$(cat ${stdenv.cc}/nix-support/dynamic-linker)"
    rpath="${lib.makeLibraryPath libs}"
    ${patchelf}/bin/patchelf --set-interpreter "$linker" "$real" || true
    ${patchelf}/bin/patchelf --force-rpath --add-rpath "$rpath" "$real" || true
    status=0
    "$real" "$@" || status=$?
    install_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/ahwoo/install"
    if [ -d "$install_dir" ]; then
      ${findutils}/bin/find "$install_dir" -type f -print |
        while IFS= read -r installed; do
          interp="$(${patchelf}/bin/patchelf --print-interpreter "$installed" 2>/dev/null)" || continue
          [ -n "$interp" ] || continue
          ${patchelf}/bin/patchelf --set-interpreter "$linker" \
            --force-rpath --set-rpath "$rpath" "$installed" 2>/dev/null || true
        done
    fi
    exit "$status"
    EOS
      ${coreutils}/bin/chmod +x "$applier"
    }

    find_rpath() {
      ${findutils}/bin/find "$1" -type f -name '*.so*' -print0 |
        while IFS= read -r -d '''''' libfile; do
          patch_rpath "$libfile"
        done
    }

    find_rpath "$install_dir"

    for binary in \
      "$install_dir/ahwoo" \
      "$install_dir/Service/ahwoo_service" \
      "$install_dir/libexec/ahwoo_tarball_update_applier"
    do
      [ -x "$binary" ] || continue
      interp="$("$patchelf_bin" --print-interpreter "$binary" 2>/dev/null)" || continue
      if [ "$interp" != "$linker" ]; then
        "$patchelf_bin" --set-interpreter "$linker" "$binary" || true
      fi
      patch_rpath "$binary"
    done

    client="$HOME/.local/share/Ahwoo/Client/Ahwoo Client/ahwoo_client"
    if [ -f "$client" ] && [ -x "$client" ]; then
      client_dir="''${client%/*}"
      interp="$("$patchelf_bin" --print-interpreter "$client" 2>/dev/null)" || true
      if [ -n "$interp" ] && [ "$interp" != "$linker" ]; then
        "$patchelf_bin" --set-interpreter "$linker" "$client" || true
      fi
      patch_rpath "$client"
      ${findutils}/bin/find "$client_dir" -maxdepth 1 -type f -name '*.so*' -print0 |
        while IFS= read -r -d '''''' clientlib; do
          patch_rpath "$clientlib"
        done
    fi

    games_dir="$HOME/Games/Ahwoo"
    if [ -d "$games_dir" ]; then
      ${findutils}/bin/find "$games_dir" -type f -print0 |
        while IFS= read -r -d '''''' gamefile; do
          interp="$("$patchelf_bin" --print-interpreter "$gamefile" 2>/dev/null)" || continue
          if [ -n "$interp" ]; then
            "$patchelf_bin" \
              --force-rpath \
              --set-interpreter "$linker" \
              --set-rpath "$libs" \
              "$gamefile" || true
          fi
        done

      ${findutils}/bin/find "$games_dir" -type f -name '*.so*' -print0 |
        while IFS= read -r -d '''''' gamemap; do
          patch_rpath "$gamemap"
        done
    fi

    staging_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/Ahwoo/Client/SelfUpdate/staging"
    mkdir -p "$staging_dir"
    ${findutils}/bin/find "$staging_dir" -type f -name 'ahwoo_tarball_update_applier' -print0 |
      while IFS= read -r -d '''''' applier; do
        patch_applier "$applier"
      done

    (
      ${inotify-tools}/bin/inotifywait -m -q -e close_write,moved_to,create -r --format '%w%f' "$staging_dir" 2>/dev/null |
        while IFS= read -r changed; do
          case "$changed" in
            */ahwoo_tarball_update_applier) patch_applier "$changed" ;;
          esac
        done
    ) &
    watcher_pid=$!
    trap 'kill "$watcher_pid" 2>/dev/null || true' EXIT INT TERM

    cd "$install_dir"
    "$install_dir/ahwoo" "$@"
    EOF
    chmod +x $out/bin/ahwoo

    cat > $out/share/applications/ahwoo.desktop <<EOF
    [Desktop Entry]
    Name=Ahwoo
    Comment=Ahwoo Game Launcher
    Exec=$out/bin/ahwoo
    Terminal=false
    Type=Application
    Categories=Game;
    StartupNotify=true
    EOF

    runHook postInstall
  '';

  meta = {
    description = "Ahwoo game launcher";
    homepage = "https://neutrino.ahwoo.com/";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "ahwoo";
  };
}
