#!/usr/bin/env bash
# Regenerates the Snarf launcher icon, themed (monochrome) icon, splash mark and
# store icon from assets/brand/snarf_mark.svg.
#
#   ./tool/brand/generate_icons.sh          # regenerate every PNG in place
#   ./tool/brand/generate_icons.sh --check  # render into a temp dir and compare
#
# The SVG is the single source of truth. The monochrome silhouette is derived
# from it (drop the visible bite disc, recolor the pebble white), so the themed
# icon can never drift from the mark.
#
# Legend for the sizes: legacy mipmaps are 48dp launcher icons, flattened onto
# the light brand plate; drawable foregrounds are the 108dp adaptive layers,
# kept transparent with the mark inset into the 66dp safe zone so the launcher
# mask cannot clip it. The 512px store icon is plated too.
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
src="$root/assets/brand/snarf_mark.svg"
res="$root/android/app/src/main/res"
store="$root/fastlane/metadata/android/en-US/images/icon.png"

check=0
if [[ "${1:-}" == "--check" ]]; then
  check=1
elif [[ -n "${1:-}" ]]; then
  echo "usage: $0 [--check]" >&2
  exit 2
fi

scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT

# In check mode everything is rendered into the scratch dir and compared with
# the checked-in files; otherwise the checked-in files are overwritten.
out="$res"
if (( check )); then out="$scratch/out"; fi

# White-fill copy of the mark without the bite disc: the themed-icon layer.
mono_svg="$scratch/snarf_mark_monochrome.svg"
sed -e '/id="bite-disc"/d' -e 's/#2563EB/#FFFFFF/' "$src" > "$mono_svg"

render() { # out size [svg]
  mkdir -p "$(dirname "$1")"
  rsvg-convert -w "$2" -h "$2" "${3:-$src}" -o "$1"
}

render_adaptive() { # out size [svg] - centers the mark in the 66dp safe zone
  local out_png="$1" size="$2" svg="${3:-$src}" inner
  inner=$(( size * 66 / 108 ))
  render "$scratch/adaptive.png" "$inner" "$svg"
  mkdir -p "$(dirname "$out_png")"
  # -strip: ImageMagick otherwise embeds date chunks, which would make --check
  # fail on every run.
  magick -size "${size}x${size}" xc:none "$scratch/adaptive.png" \
    -gravity center -composite -strip "$out_png"
}

# Flattens a transparent render onto the light brand plate. Legacy launcher
# icons have no night variant, so they always use Brand.canvas (#FFF3E4);
# without a plate a transparent icon floats on the launcher wallpaper.
plate() { # in out
  mkdir -p "$(dirname "$2")"
  magick "$1" -background '#FFF3E4' -flatten -strip "$2"
}

generated=()

# Legacy launcher icons (API 24-25 launchers use these directly).
for pair in "mdpi 48" "hdpi 72" "xhdpi 96" "xxhdpi 144" "xxxhdpi 192"; do
  read -r density size <<< "$pair"
  path="mipmap-$density/ic_launcher.png"
  render "$scratch/legacy.png" "$size"
  plate "$scratch/legacy.png" "$out/$path"
  generated+=("$path")
done

# Adaptive icon layers: foreground and monochrome, 108dp canvas per density.
for pair in "mdpi 108" "hdpi 162" "xhdpi 216" "xxhdpi 324" "xxxhdpi 432"; do
  read -r density size <<< "$pair"
  path="drawable-$density/ic_launcher_foreground.png"
  render_adaptive "$out/$path" "$size"
  generated+=("$path")
  path="drawable-$density/ic_launcher_monochrome.png"
  render_adaptive "$out/$path" "$size" "$mono_svg"
  generated+=("$path")
done

# Store listing icon, 512x512.
if (( check )); then
  store_out="$scratch/fastlane-icon.png"
else
  store_out="$store"
fi
mkdir -p "$(dirname "$store_out")"
rsvg-convert -w 512 -h 512 "$src" -o "$scratch/store.png"
plate "$scratch/store.png" "$store_out"

if (( check )); then
  stale=0
  for path in "${generated[@]}"; do
    if ! cmp -s "$out/$path" "$res/$path"; then
      echo "out of date: android/app/src/main/res/$path" >&2
      stale=1
    fi
  done
  if ! cmp -s "$store_out" "$store"; then
    echo "out of date: fastlane/metadata/android/en-US/images/icon.png" >&2
    stale=1
  fi
  if (( stale )); then
    echo "run ./tool/brand/generate_icons.sh to regenerate" >&2
    exit 1
  fi
  echo "brand icons are up to date"
else
  echo "brand icons regenerated"
fi
