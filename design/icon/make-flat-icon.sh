#!/bin/zsh
# Rebuilds the app's flat icon from the five layers in this folder:
#   1. AppIcon-flat.svg: the layers over the background gradient, a full-bleed square (macOS masks the corners and
#      adds its own effects, so there is no shape mask and no shadow; Apple's Human Interface Guidelines, app icons).
#   2. Each size the AppIcon set needs, rendered from the vector with Quick Look (qlmanage), into the set.
# Uses only tools that come with macOS. Run it from anywhere: ./make-flat-icon.sh
set -euo pipefail

here=${0:A:h}
set_dir="$here/../../EasyCatch/EasyCatch/Assets.xcassets/AppIcon.appiconset"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

python3 -I - "$here" <<'EOF'
import glob, os, re, sys
d = sys.argv[1]
parts = []
for f in sorted(glob.glob(os.path.join(d, "[1-5]-*.svg"))):
    s = open(f).read()
    inner = re.sub(r'^\s*<svg[^>]*>\s*', '', s, count=1)
    inner = re.sub(r'\s*</svg>\s*$', '', inner)
    parts.append(f'<g fill="none">\n{inner}\n</g>')
svg = ('<svg width="1024" height="1024" viewBox="0 0 1024 1024" xmlns="http://www.w3.org/2000/svg">\n'
       '<!-- Easy Catch app icon, flat: the five layers in this folder over the background gradient. Full-bleed square:\n'
       '     macOS masks the corners itself and adds its own effects, so there is no shape mask and no shadow here. -->\n'
       '<defs><linearGradient id="background" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3474BA"/><stop offset="1" stop-color="#0F4C81"/></linearGradient></defs>\n'
       '<rect width="1024" height="1024" fill="url(#background)"/>\n'
       + "\n".join(parts) + '\n</svg>\n')
open(os.path.join(d, "AppIcon-flat.svg"), "w").write(svg)
EOF

# The set's slots: points x scale = pixels.
for slot in 16:1 16:2 32:1 32:2 128:1 128:2 256:1 256:2 512:1 512:2; do
  pt=${slot%%:*}; scale=${slot##*:}; px=$(( pt * scale ))
  name="icon_${pt}x${pt}"; [[ $scale == 2 ]] && name="${name}@2x"
  mkdir -p "$work/$px"
  [[ -f "$work/$px/AppIcon-flat.svg.png" ]] || qlmanage -t -s $px -o "$work/$px" "$here/AppIcon-flat.svg" >/dev/null 2>&1
  cp "$work/$px/AppIcon-flat.svg.png" "$set_dir/$name.png"
  echo "$name.png  ${px} px"
done
