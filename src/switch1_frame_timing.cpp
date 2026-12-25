#include "switch1_frame_timing.h"

#if defined(FLIPENDO_SWITCH1)

#include <surrealwidgets/switch_startup_log.h>

#include <chrono>
#include <cstdio>
#include <cstring>

namespace
{
	using clock = std::chrono::steady_clock;

	struct Sample
	{
		double tick = 0;
		double audio = 0;
		double mount = 0;
		double coll = 0;
		double anim = 0;
		double draw = 0;
		double walk = 0;
		double skyWalk = 0;
		double skyDraw = 0;
		double nodes = 0;
		double actors = 0;
		double trans = 0;
		double light = 0;
		double fence = 0;
		double present = 0;
		double acquire = 0;
		int surfs = 0;
		int clipSurfs = 0;
		int clipTris = 0;
		int foliage = 0;
		int lightmaps = 0;
	};

	Sample g_cur;
	Sample g_sum;
	int g_frames = 0;
	clock::time_point g_lastLog{};
	clock::time_point g_lastFrame{};
	bool g_targetsLogged = false;
	int g_width = 0;
	int g_height = 0;
	int g_samples = 0;
	int g_vsync = 0;
	char g_playerState[32] = "-";
	Sample g_stall;
	double g_stallFrameMs = 0;
	char g_stallState[32] = "-";
	bool g_stallPending = false;

	double NowMs()
	{
		static const clock::time_point start = clock::now();
		return std::chrono::duration<double, std::milli>(clock::now() - start).count();
	}

	void Add(Sample& dst, const Sample& src)
	{
		dst.tick += src.tick;
		dst.audio += src.audio;
		dst.mount += src.mount;
		dst.coll += src.coll;
		dst.anim += src.anim;
		dst.draw += src.draw;
		dst.walk += src.walk;
		dst.skyWalk += src.skyWalk;
		dst.skyDraw += src.skyDraw;
		dst.nodes += src.nodes;
		dst.actors += src.actors;
		dst.trans += src.trans;
		dst.light += src.light;
		dst.fence += src.fence;
		dst.present += src.present;
		dst.acquire += src.acquire;
		dst.surfs += src.surfs;
		dst.clipSurfs += src.clipSurfs;
		dst.clipTris += src.clipTris;
		dst.foliage += src.foliage;
		dst.lightmaps += src.lightmaps;
	}

	void LogClocks(const char* when)
	{
		// Clock sessions stay closed. Do not read or reboost pcv/clkrst here.
		SwitchStartupLog("clocks %s skipped", when);
	}
}

double Switch1TimingNow()
{
	return NowMs();
}

void Switch1TimingHoldClocks()
{
}

void Switch1TimingNoteTargets(int width, int height, int samples, int vsync)
{
	g_width = width;
	g_height = height;
	g_samples = samples;
	g_vsync = vsync;
	if (g_targetsLogged)
		return;
	g_targetsLogged = true;
	SwitchStartupLog("targets %dx%d samples=%d vsync=%d color=RGBA16F hit=R32 depth=D32 clip=NOSSE",
		width, height, samples, vsync);
	LogClocks("targets");
}

void Switch1TimingTick(double ms) { g_cur.tick += ms; }
void Switch1TimingAudio(double ms) { g_cur.audio += ms; }
void Switch1TimingMount(double ms) { g_cur.mount += ms; }
void Switch1TimingCollision(double ms) { g_cur.coll += ms; }
void Switch1TimingAnimation(double ms) { g_cur.anim += ms; }
void Switch1TimingDraw(double ms)
{
	g_cur.draw += ms;
	if (g_stallPending)
		g_stall.draw = ms;
}

void Switch1TimingNotePlayer(const char* state)
{
	std::strncpy(g_playerState, (state && state[0]) ? state : "-", sizeof(g_playerState) - 1);
	g_playerState[sizeof(g_playerState) - 1] = 0;
}

static bool MountStateName(const char* state)
{
	return std::strcmp(state, "FallingMount") == 0
		|| std::strcmp(state, "Mounting") == 0
		|| std::strcmp(state, "MountFinish") == 0;
}

void Switch1TimingProcess(int portalDepth, double ms, int surfs, int clipSurfs, int clipTris)
{
	if (portalDepth == 0)
	{
		g_cur.walk += ms;
		g_cur.surfs = surfs;
		g_cur.clipSurfs = clipSurfs;
		g_cur.clipTris = clipTris;
	}
	else
	{
		g_cur.skyWalk += ms;
	}
}

void Switch1TimingSky(double ms) { g_cur.skyDraw += ms; }
void Switch1TimingNodes(double ms) { g_cur.nodes += ms; }
void Switch1TimingActors(double ms) { g_cur.actors += ms; }
void Switch1TimingTrans(double ms) { g_cur.trans += ms; }

void Switch1TimingLightmap(double ms)
{
	g_cur.light += ms;
	g_cur.lightmaps++;
}

void Switch1TimingFoliage(bool foliage)
{
	if (foliage)
		g_cur.foliage++;
}

void Switch1TimingFence(double ms) { g_cur.fence += ms; }
void Switch1TimingPresent(double ms) { g_cur.present += ms; }
void Switch1TimingAcquire(double ms) { g_cur.acquire += ms; }

void Switch1TimingFrameEnd(const char* mapName)
{
	const clock::time_point now = clock::now();
	double frameMs = 0;
	if (g_lastFrame.time_since_epoch().count() != 0)
		frameMs = std::chrono::duration<double, std::milli>(now - g_lastFrame).count();
	g_lastFrame = now;

	g_stall = g_cur;
	g_stallFrameMs = frameMs;
	std::strncpy(g_stallState, g_playerState, sizeof(g_stallState) - 1);
	g_stallState[sizeof(g_stallState) - 1] = 0;
	g_stallPending = true;

	Add(g_sum, g_cur);
	g_sum.surfs = g_cur.surfs;
	g_sum.clipSurfs = g_cur.clipSurfs;
	g_sum.clipTris = g_cur.clipTris;
	g_frames++;
	g_cur = Sample{};

	static bool playLog = false;
	if (!playLog)
	{
		playLog = true;
		SwitchStartupDeferFlush();
	}

	if (g_lastLog.time_since_epoch().count() == 0)
		g_lastLog = now;
	const double since = std::chrono::duration<double>(now - g_lastLog).count();
	if (since < 1.0 || g_frames <= 0)
		return;

	const double n = (double)g_frames;
	const char* map = (mapName && mapName[0]) ? mapName : "-";
	SwitchStartupLog("split map=%s n=%d frame=%.1f tick=%.1f audio=%.1f walk=%.1f skyW=%.1f skyD=%.1f nodes=%.1f actors=%.1f",
		map, g_frames, frameMs,
		g_sum.tick / n, g_sum.audio / n, g_sum.walk / n, g_sum.skyWalk / n, g_sum.skyDraw / n,
		g_sum.nodes / n, g_sum.actors / n);
	SwitchStartupLog("split2 light=%.1f/%d foliage=%d trans=%.1f fence=%.1f present=%.1f acquire=%.1f surf=%d clip=%d/%d",
		g_sum.light / n, (int)(g_sum.lightmaps / n + 0.5),
		(int)(g_sum.foliage / n + 0.5), g_sum.trans / n,
		g_sum.fence / n, g_sum.present / n, g_sum.acquire / n,
		g_sum.surfs, g_sum.clipSurfs, g_sum.clipTris);
	LogClocks("frame");

	g_sum = Sample{};
	g_frames = 0;
	g_lastLog = now;
	(void)NowMs;
}

void Switch1TimingWriteStall()
{
	if (!g_stallPending)
		return;
	g_stallPending = false;
	// The once-a-second split keeps only the last frame of the window, so a
	// ledge stall in the middle of the second never appears there. Write the
	// stall frame itself, and the mount frames around it, when SwitchLog is on.
	// SwitchStartupLog returns immediately when SwitchLog is not true.
	if (g_stallFrameMs < 80.0 && !MountStateName(g_stallState))
		return;
	SwitchStartupLog("stall frame=%.1f tick=%.1f mount=%.1f coll=%.1f anim=%.1f audio=%.1f draw=%.1f present=%.1f fence=%.1f state=%s",
		g_stallFrameMs, g_stall.tick, g_stall.mount, g_stall.coll, g_stall.anim, g_stall.audio, g_stall.draw,
		g_stall.acquire + g_stall.present, g_stall.fence, g_stallState);
}

#endif
