// spikes are up on beats 1 & 3, down on beats 2 & 4
if (global.beat_new)
{
    sprite_index = spike_is_up() ? spr_spike_up : spr_spike_down;
}
