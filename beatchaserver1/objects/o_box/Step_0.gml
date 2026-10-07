// glides from move_from to move_to on the same beat-synced ease o_player uses, so a push
// lands in step with the player instead of snapping or drifting out of sync. o_player re-anchors
// move_from to move_to for every box at the start of each beat before pushing any of them, so
// this sits dead still (no bounce) on every beat it isn't actually shoved
var ease_t = ease_out_elastic(global.beat_progress);
x = lerp(move_from_x, move_to_x, ease_t);
y = lerp(move_from_y, move_to_y, ease_t);

depth = -y;
