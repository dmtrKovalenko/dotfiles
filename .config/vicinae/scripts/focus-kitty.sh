#!/bin/sh
# @vicinae.schemaVersion 1
# @vicinae.title Focus kitty
# @vicinae.mode silent
# @vicinae.exec ["/bin/sh"]

exec /bin/sh "${0%/*}/../focus-in-rift.sh" net.kovidgoyal.kitty "kitty"
