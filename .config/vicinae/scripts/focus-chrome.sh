#!/bin/sh
# @vicinae.schemaVersion 1
# @vicinae.title Focus Chrome
# @vicinae.mode silent
# @vicinae.exec ["/bin/sh"]

exec /bin/sh "${0%/*}/../focus-in-rift.sh" com.google.Chrome "Chrome"
