{ pkgs, ... }:

let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;

  paste =
    if isDarwin then
      "${pkgs.pngpaste}/bin/pngpaste -"
    else
      "${pkgs.wl-clipboard}/bin/wl-paste -t image/png";
  hasText =
    if isDarwin then
      ''[ -n "$(/usr/bin/pbpaste)" ]''
    else
      "${pkgs.wl-clipboard}/bin/wl-paste --list-types | ${pkgs.gnugrep}/bin/grep -q '^text/'";
  copy = if isDarwin then "/usr/bin/pbcopy" else "${pkgs.wl-clipboard}/bin/wl-copy";

  notifySend = "${pkgs.libnotify}/bin/notify-send";

  notifyFunctions =
    if isDarwin then
      ''
        notify() {
          /usr/bin/osascript -e 'on run argv' \
            -e 'display notification (item 1 of argv) with title "OCR Clipboard"' \
            -e 'end run' "$1"
        }
      ''
    else
      ''
        id=$(${notifySend} -p -a "OCR Clipboard" "Recognizing text…")
        notify() { ${notifySend} -a "OCR Clipboard" -r "$id" "$1"; }
      '';
in
{
  xdg.dataFile."vicinae/scripts/ocr-clipboard.sh".source =
    pkgs.writeShellScript "vicinae-ocr-clipboard" ''
      # @vicinae.schemaVersion 1
      # @vicinae.title OCR Clipboard Image
      # @vicinae.mode compact
      # @vicinae.icon 📋

      ${notifyFunctions}
      fail() {
        notify "$1"
        echo "$1"
        exit 1
      }

      ${if isDarwin then ''notify "Recognizing text…"'' else ""}

      image=$(mktemp)
      trap 'rm -f "$image"' EXIT

      if ! ${paste} >"$image" 2>/dev/null || [ ! -s "$image" ]; then
        if ${hasText}; then
          notify "Clipboard is already text"
          echo "Clipboard is already text"
          exit 0
        fi
        fail "No image or text on the clipboard"
      fi

      text=$(${pkgs.tesseract}/bin/tesseract "$image" - 2>/dev/null | ${pkgs.coreutils}/bin/tr -d '\f') \
        || fail "OCR failed"
      [ -n "$(printf '%s' "$text" | ${pkgs.coreutils}/bin/tr -d '[:space:]')" ] \
        || fail "No text found in the image"

      printf '%s' "$text" | ${copy}
      notify "Copied ''${#text} characters"
      echo "Copied ''${#text} characters"
    '';
}
