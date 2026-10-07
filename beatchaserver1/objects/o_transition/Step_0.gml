timer += delta_time / 1000000;

if (timer >= TRANSITION_DURATION) instance_destroy();
