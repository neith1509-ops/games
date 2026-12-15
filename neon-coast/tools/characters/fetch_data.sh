#!/bin/sh
# Copies the CC0 data files used by build.py from a clone of github.com/makehumancommunity/mpfb2.
# usage: fetch_data.sh <mpfb2 clone>
set -e
out="$(cd "$(dirname "$0")" && pwd)/data"
for f in 3dobjs/base.obj rigs/standard/rig.game_engine.json rigs/standard/weights.game_engine.json textures/mpfb_lips.jpg \
  targets/macrodetails/caucasian-female-young.target.gz targets/macrodetails/african-female-young.target.gz targets/macrodetails/asian-female-young.target.gz \
  targets/macrodetails/universal-female-young-averagemuscle-averageweight.target.gz \
  targets/breast/female-young-averagemuscle-averageweight-maxcup-maxfirmness.target.gz \
  targets/expression/units/caucasian/eye-left-closure.target.gz targets/expression/units/caucasian/eye-right-closure.target.gz \
  targets/expression/units/caucasian/mouth-open.target.gz targets/expression/units/caucasian/mouth-corner-puller.target.gz \
  targets/expression/units/caucasian/eyebrows-left-up.target.gz targets/expression/units/caucasian/eyebrows-right-up.target.gz; do
  git -C "$1" show "HEAD:src/mpfb/data/$f" > "$out/$(basename "$f")"
done
git -C "$1" show HEAD:LICENSE.ASSETS.md > "$out/LICENSE_MPFB_ASSETS_CC0.md"
