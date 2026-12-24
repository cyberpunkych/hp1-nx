#include "switch1_applet_gate.h"

#if defined(FLIPENDO_SWITCH1)

#include "flipendo_sd_root.h"
#include <surrealwidgets/switch_startup_log.h>

#include <switch.h>

#include <cstdio>
#include <sys/stat.h>

namespace
{
	bool IsTitleLaunch(AppletType type)
	{
		return type == AppletType_Application || type == AppletType_SystemApplication;
	}

	void LogLine(const char* line)
	{
		if (!SwitchStartupLoggingEnabled())
			return;
		mkdir("sdmc:/switch", 0777);
		mkdir(FLIPENDO_SD_ROOT, 0777);
		FILE* log = fopen(FLIPENDO_SD_ROOT "/startup.log", "a");
		if (!log)
			return;
		fprintf(log, "%s\n", line);
		fclose(log);
	}

	void LogAppletBlock(AppletType type)
	{
		char line[96];
		snprintf(line, sizeof(line), "FAIL applet mode type=%d; hold R and launch a title", (int)type);
		LogLine(line);
	}

	void ShowHoldRMessage()
	{
		consoleInit(NULL);
		printf("\n");
		printf("  Harry Potter\n\n");
		printf("  This homebrew must be started by holding R\n");
		printf("  and launching a title.\n\n");
		printf("  Album / applet mode cannot run the game.\n");
		printf("  Close this, hold R, and open a game to start\n");
		printf("  Flipendo with full application memory.\n\n");
		printf("  Press A to exit.\n");
		consoleUpdate(NULL);

		padConfigureInput(1, HidNpadStyleSet_NpadStandard);
		PadState pad;
		padInitializeDefault(&pad);

		while (appletMainLoop())
		{
			padUpdate(&pad);
			const u64 down = padGetButtonsDown(&pad);
			if (down & (HidNpadButton_A | HidNpadButton_Plus | HidNpadButton_B))
				break;
			consoleUpdate(NULL);
		}

		consoleExit(NULL);
	}

}

bool Switch1RequireTitleLaunch()
{
	const AppletType type = appletGetAppletType();
	if (IsTitleLaunch(type))
		return true;

	LogAppletBlock(type);
	ShowHoldRMessage();
	return false;
}

void Switch1HoldClocks()
{
}

bool Switch1ReadClocks(unsigned* cpuHz, unsigned* gpuHz, unsigned* emcHz)
{
	*cpuHz = 0;
	*gpuHz = 0;
	*emcHz = 0;
	return false;
}

void Switch1BoostClocks()
{
	// Do not open or hold pcv/clkrst sessions. A failed clock service must not
	// stop the splash, and this console also runs the hoc-clk sysmodule.
	SwitchStartupLog("clocks skipped");
}

#else

bool Switch1RequireTitleLaunch()
{
	return true;
}

#endif
