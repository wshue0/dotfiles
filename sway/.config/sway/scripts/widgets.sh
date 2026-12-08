#!/usr/bin/env bash
# Sway version of ~/.scripts/widgets.sh. Placement (floating, size, position, workspace 10)
# is done by for_window rules in ~/.config/sway/config, matched on the kitty --class (app_id).
kitty --title vis --class vis vis &
kitty --hold --title arch --class arch --override font_size=9 neofetch --logo &
kitty --hold --title hexblock --class hexblock ~/.scripts/hex-block.sh &
kitty --hold --title star --class star starfetch -r &
kitty --title clock --class clock tty-clock -t -c &
kitty --hold --title fetch --class fetch --override font_size=9 neofetch --stdout &
kitty --hold --title lyrics --class lyrics --override font_size=16 sptlrx --current "bold,#F5C2E7" &
