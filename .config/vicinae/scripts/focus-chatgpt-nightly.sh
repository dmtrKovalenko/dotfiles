#!/bin/sh
# @vicinae.schemaVersion 1
# @vicinae.title Focus ChatGPT Nightly
# @vicinae.mode silent
# @vicinae.exec ["/bin/sh"]

exec /bin/sh "${0%/*}/../focus-in-rift.sh" com.openai.codex.nightly "ChatGPT Nightly"
