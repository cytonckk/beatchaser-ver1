var elapsed = (current_time - loop_start) / 1000;

if (elapsed >= loop_length)
{
    audio_stop_sound(snd_music);
    audio_play_sound(snd_music, 1, false);

    loop_start = current_time;
    elapsed = 0;
}

// --- drive the beat clock straight off the audio-sync'd elapsed time ---
var beat_total = floor(elapsed / global.beat_length);

global.beat_progress   = (elapsed - beat_total * global.beat_length) / global.beat_length;
global.beat_in_measure = (beat_total mod BEATS_PER_MEASURE) + 1;
global.beat_new        = (beat_total != beat_total_prev);

beat_total_prev   = beat_total;
global.beat_total = beat_total;

if (global.beat_new)
{
    scr_brick_cycle_advance();
}
