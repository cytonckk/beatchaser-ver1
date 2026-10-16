// start already on the player so the view doesn't glide in from wherever it was placed in the room
if (instance_exists(o_player))
{
    x = o_player.x;
    y = o_player.y;
}
