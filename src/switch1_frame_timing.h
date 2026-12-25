#pragma once

#if defined(FLIPENDO_SWITCH1)

double Switch1TimingNow();
void Switch1TimingHoldClocks(); // no-op; clock sessions stay closed
void Switch1TimingNoteTargets(int width, int height, int samples, int vsync);
void Switch1TimingTick(double ms);
void Switch1TimingAudio(double ms);
void Switch1TimingMount(double ms);
void Switch1TimingCollision(double ms);
void Switch1TimingAnimation(double ms);
void Switch1TimingDraw(double ms);
void Switch1TimingNotePlayer(const char* state);
void Switch1TimingWriteStall();
void Switch1TimingProcess(int portalDepth, double ms, int surfs, int clipSurfs, int clipTris);
void Switch1TimingSky(double ms);
void Switch1TimingNodes(double ms);
void Switch1TimingActors(double ms);
void Switch1TimingTrans(double ms);
void Switch1TimingLightmap(double ms);
void Switch1TimingFoliage(bool foliage);
void Switch1TimingFence(double ms);
void Switch1TimingPresent(double ms);
void Switch1TimingAcquire(double ms);
void Switch1TimingFrameEnd(const char* mapName);

#else

inline double Switch1TimingNow() { return 0; }
inline void Switch1TimingHoldClocks() {}
inline void Switch1TimingNoteTargets(int, int, int, int) {}
inline void Switch1TimingTick(double) {}
inline void Switch1TimingAudio(double) {}
inline void Switch1TimingMount(double) {}
inline void Switch1TimingCollision(double) {}
inline void Switch1TimingAnimation(double) {}
inline void Switch1TimingDraw(double) {}
inline void Switch1TimingNotePlayer(const char*) {}
inline void Switch1TimingWriteStall() {}
inline void Switch1TimingProcess(int, double, int, int, int) {}
inline void Switch1TimingSky(double) {}
inline void Switch1TimingNodes(double) {}
inline void Switch1TimingActors(double) {}
inline void Switch1TimingTrans(double) {}
inline void Switch1TimingLightmap(double) {}
inline void Switch1TimingFoliage(bool) {}
inline void Switch1TimingFence(double) {}
inline void Switch1TimingPresent(double) {}
inline void Switch1TimingAcquire(double) {}
inline void Switch1TimingFrameEnd(const char*) {}

#endif
