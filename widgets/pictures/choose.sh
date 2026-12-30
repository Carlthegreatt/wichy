#!/bin/bash
# Asks which pictures to show and saves the choice. Cancelling keeps the old one.
picked=$(omarchy-file-select --title "Choose pictures" --multiple --extensions "jpg jpeg png webp gif bmp")
case $? in
0) ;;
1) exit ;; # nothing picked
*) exec notify-send "Pictures" "The file chooser did not open" ;;
esac

file=$WICHY_STORE/pictures/settings.json
new=$(mktemp "$file.XXXXXX") && jq -Rn '{ pictures: [inputs] }' <<<"$picked" >"$new" && mv -f "$new" "$file" && exit
rm -f "$new"
notify-send "Pictures" "Can't save $file"
