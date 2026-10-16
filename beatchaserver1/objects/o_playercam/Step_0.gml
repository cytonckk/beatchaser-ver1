// glide toward the player's current y each frame instead of re-simulating the player's own
// grid movement -- that old approach could desync from the player (e.g. keep advancing through
// a wall the player was actually blocked by) since it tracked input/collisions independently.
if (instance_exists(o_player))
{
    x = lerp(x, o_player.x, CAMERA_FOLLOW_SPEED);
    y = lerp(y, o_player.y, CAMERA_FOLLOW_SPEED);
}
