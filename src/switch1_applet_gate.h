#pragma once

// Returns true when startup may continue. In Album/applet mode this shows
// a hold-R message on the console framebuffer and returns false.
bool Switch1RequireTitleLaunch();

// Leave CPU, GPU, and memory clocks to the system. Does not open pcv or
// clkrst sessions. Call only after a title-override launch.
void Switch1BoostClocks();

// No-op. The build does not hold clock sessions.
void Switch1HoldClocks();

// Clock reads are disabled. Always returns false.
bool Switch1ReadClocks(unsigned* cpuHz, unsigned* gpuHz, unsigned* emcHz);
