#!/bin/sh
# @vicinae.schemaVersion 1
# @vicinae.title Focus Chrome
# @vicinae.mode silent
# @vicinae.exec ["/bin/sh"]

PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
# Machine-local browser: set with `yadm config local.browser-bundle com.brave.Browser`
# (and local.browser-name). Unset means Chrome, so other machines are unaffected.
browser_bundle=$(yadm config local.browser-bundle 2>/dev/null || true)
browser_name=$(yadm config local.browser-name 2>/dev/null || true)
[ -n "$browser_bundle" ] || browser_bundle=com.google.Chrome
[ -n "$browser_name" ] || browser_name=Chrome

exec /bin/sh "${0%/*}/../focus-in-rift.sh" "$browser_bundle" "$browser_name"
