#include "Precomp.h"
#include "KW.h"
#include "Packages/Engine/Actors/UActor.h"
#include <surrealwidgets/switch_startup_log.h>
#include <chrono>

// Held AltFire stays in playeraiming. While the yellow reticle is on a wall, Target.setTarget
// finds no blocking actor in TraceActors (the level BSP hit is left out) and calls
// baseHarry.ExtendTarget, which runs VisibleActors over every actor. These counters record
// that scan and the frame time for the hold, then write one startup.log line on release.

namespace KW
{
	namespace
	{
		bool g_aiming = false;
		int g_frames = 0;
		float g_frameSum = 0.0f;
		float g_frameMax = 0.0f;
		float g_visSum = 0.0f;
		float g_visMax = 0.0f;
		int g_checksSum = 0;
		int g_checksMax = 0;
		float g_frameVisMs = 0.0f;
		int g_frameChecks = 0;
		float g_shownVisMs = 0.0f;
	}

	void HeldAimNoteVisible(float ms, int checks)
	{
#if defined(FLIPENDO_SWITCH1)
		if (ms < 0.0f)
			ms = 0.0f;
		g_frameVisMs += ms;
		g_frameChecks += checks;
#else
		(void)ms;
		(void)checks;
#endif
	}

	void HeldAimPresent(bool aiming, float frameMs)
	{
#if defined(FLIPENDO_SWITCH1)
		if (aiming)
		{
			if (!g_aiming)
			{
				g_frames = 0;
				g_frameSum = 0.0f;
				g_frameMax = 0.0f;
				g_visSum = 0.0f;
				g_visMax = 0.0f;
				g_checksSum = 0;
				g_checksMax = 0;
			}
			g_aiming = true;
			g_shownVisMs = g_frameVisMs;
			if (frameMs > 0.0f)
			{
				g_frames++;
				g_frameSum += frameMs;
				if (frameMs > g_frameMax)
					g_frameMax = frameMs;
				g_visSum += g_frameVisMs;
				if (g_frameVisMs > g_visMax)
					g_visMax = g_frameVisMs;
				g_checksSum += g_frameChecks;
				if (g_frameChecks > g_checksMax)
					g_checksMax = g_frameChecks;
			}
		}
		else if (g_aiming)
		{
			const float avgFrame = g_frames > 0 ? g_frameSum / (float)g_frames : 0.0f;
			const float avgVis = g_frames > 0 ? g_visSum / (float)g_frames : 0.0f;
			const int avgChecks = g_frames > 0 ? g_checksSum / g_frames : 0;
			SwitchStartupLog("aim hold frames=%d frame=%.1fms max=%.1f vis=%.1fms max=%.1f checks=%d max=%d",
				g_frames, avgFrame, g_frameMax, avgVis, g_visMax, avgChecks, g_checksMax);
			g_aiming = false;
			g_shownVisMs = 0.0f;
		}
		g_frameVisMs = 0.0f;
		g_frameChecks = 0;
#else
		(void)aiming;
		(void)frameMs;
#endif
	}

	float HeldAimVisibleMs()
	{
		return g_shownVisMs;
	}

	bool HeldAimActive()
	{
		return g_aiming;
	}
}
