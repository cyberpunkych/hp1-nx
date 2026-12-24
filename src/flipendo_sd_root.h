#pragma once

// Switch 2 keeps sdmc:/switch/flipendo. Original Switch uses a separate tree
// so a shared SD card cannot mix saves, settings, or game folders.
#ifndef FLIPENDO_SD_ROOT
#if defined(FLIPENDO_SWITCH1)
#define FLIPENDO_SD_ROOT "sdmc:/switch/flipendo-nx"
#else
#define FLIPENDO_SD_ROOT "sdmc:/switch/flipendo"
#endif
#endif
