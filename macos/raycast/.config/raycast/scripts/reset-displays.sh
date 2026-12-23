#!/bin/bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Reset Displays
# @raycast.mode compact

# Optional parameters:
# @raycast.icon 🖥️
# @raycast.packageName Misc
# @raycast.description Resets the display configuration to the default.

# Documentation:
# @raycast.author Alexander Hofbauer
# @raycast.authorURL https://github.com/derhofbauer

/usr/bin/env php ~/.zsh/scripts/reset-displays.php

echo "✅ Displays reset successfully."
