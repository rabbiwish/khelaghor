#!/bin/sh
# build/web আর server থেকে Vercel-এর প্যাকেট বানায়: sh tool/pack.sh <আউটপুট.tgz>
set -e
O=build/output; rm -rf $O; mkdir -p $O/functions/api
cp -r build/web $O/static; rm -rf $O/static/canvaskit $O/static/.last_build_id
[ -f build/khelaghor.apk ] && cp build/khelaghor.apk $O/static/
cp server/config.json $O/; cp -r server/khela.func $O/functions/api/
dart compile js -O2 --no-source-maps -o $O/functions/api/khela.func/khela.js server/entry.dart >/dev/null
rm -f $O/functions/api/khela.func/khela.js.deps
K=$(grep -o "sb_publishable_[A-Za-z0-9_-]*" lib/session.dart); sed -i "s/@@KEY@@/$K/" $O/functions/api/khela.func/index.js
tar -czf "$1" -C $O .
sha256sum "$1"
