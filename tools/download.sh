#!/usr/bin/env bash
# Optional original asset sources. Run only to regenerate GLBs.
set -eu
cd "$(dirname "$0")"
commit=232321450cb8f1090efb30dd70465c6749dc94d6
curl -fsSL "https://codeload.github.com/makehumancommunity/mpfb2/zip/$commit" -o mp.zip
unzip -qo mp.zip "*/src/mpfb/data/*" "*/LICENSE.ASSETS.md"
ln -sfn "mpfb2-$commit" mpfb2-master
for p in makehuman_system_assets hair01 glasses01 shirts01 shirts02 pants01 pants02 shoes01 shoes02; do
  license=cc0
  if [[ $p == *02 ]]; then license=ccby; fi
  url="asset_packs/$p/${p}_${license}.zip"
  if [[ ! -e "$p.zip" ]]; then
    curl -fsSL "https://files.makehumancommunity.org/$url" -o "$p.zip" || curl -fsSL "https://files2.makehumancommunity.org/$url" -o "$p.zip"
  fi
  unzip -qo "$p.zip" -d assets
done
