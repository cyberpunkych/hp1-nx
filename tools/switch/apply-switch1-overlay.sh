#!/usr/bin/env bash
# After src/surreal-patches are applied, point SD paths at flipendo-nx and
# skip Switch 2-only HID APIs. Safe to run more than once.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
ENGINE="$ROOT/src/engine"

python3 - "$ROOT" "$ENGINE" <<'PY'
from pathlib import Path
import sys

root = Path(sys.argv[1])
engine = Path(sys.argv[2])

def rewrite(path: Path, pairs):
    text = path.read_text()
    orig = text
    for old, new in pairs:
        if old in text:
            text = text.replace(old, new)
        elif new not in text:
            raise SystemExit(f"{path}: missing expected text:\n{old}")
    if text != orig:
        path.write_text(text)
        print(f"overlay {path.relative_to(root)}")
    else:
        print(f"overlay already {path.relative_to(root)}")

# File.cpp
p = engine / "SurrealEngine/Utils/File.cpp"
text = p.read_text()
if '#include "flipendo_sd_root.h"' not in text:
    text = text.replace(
        '#include <surrealwidgets/switch_startup_log.h>\n#endif',
        '#include <surrealwidgets/switch_startup_log.h>\n#include "flipendo_sd_root.h"\n#endif',
        1,
    )
    p.write_text(text)
rewrite(p, [
    ('homeDir = "sdmc:/switch/flipendo";', 'homeDir = FLIPENDO_SD_ROOT;'),
    ('setenv("HOME", "sdmc:/switch/flipendo", 0);', 'setenv("HOME", FLIPENDO_SD_ROOT, 0);'),
    ('"sdmc:/switch/flipendo/SurrealEngine.pk3"', 'FLIPENDO_SD_ROOT "/SurrealEngine.pk3"'),
    ('return "sdmc:/switch/flipendo/";', 'return FLIPENDO_SD_ROOT "/";'),
    ('"sdmc:/switch/flipendo/fonts"', 'FLIPENDO_SD_ROOT "/fonts"'),
])

p = engine / "SurrealEngine/UI/WidgetResourceData.cpp"
text = p.read_text()
if '#include "flipendo_sd_root.h"' not in text:
    text = text.replace(
        '#include <surrealwidgets/switch_startup_log.h>\n',
        '#include <surrealwidgets/switch_startup_log.h>\n#include "flipendo_sd_root.h"\n',
        1,
    )
    p.write_text(text)
rewrite(p, [
    ('"sdmc:/switch/flipendo/SurrealEngine.pk3"', 'FLIPENDO_SD_ROOT "/SurrealEngine.pk3"'),
])

p = engine / "SurrealEngine/LauncherSettings.cpp"
text = p.read_text()
if '#include "flipendo_sd_root.h"' not in text:
    text = text.replace(
        '#include <surrealwidgets/switch_startup_log.h>\n',
        '#include <surrealwidgets/switch_startup_log.h>\n#include "flipendo_sd_root.h"\n',
        1,
    )
    p.write_text(text)
rewrite(p, [
    ('"sdmc:/switch/flipendo/games/HP"', 'FLIPENDO_SD_ROOT "/games/HP"'),
])

p = engine / "SurrealWidgets/src/window/switch/switch_startup_log.cpp"
text = p.read_text()
if '#include "flipendo_sd_root.h"' not in text:
    text = text.replace(
        '#include "surrealwidgets/switch_startup_log.h"\n',
        '#include "surrealwidgets/switch_startup_log.h"\n#include "flipendo_sd_root.h"\n',
        1,
    )
    p.write_text(text)
text = p.read_text()
if "#include <system_error>" not in text:
    text = text.replace("#include <mutex>\n", "#include <mutex>\n#include <system_error>\n", 1)
    p.write_text(text)
rewrite(p, [
    ('static const char* const kLogDir = "sdmc:/switch/flipendo";',
     'static const char* const kLogDir = FLIPENDO_SD_ROOT;'),
    ('static const char* const kLogPath = "sdmc:/switch/flipendo/startup.log";',
     'static const char* const kLogPath = FLIPENDO_SD_ROOT "/startup.log";'),
])

p = engine / "SurrealWidgets/src/core/resourcedata_switch.cpp"
text = p.read_text()
if '#include "flipendo_sd_root.h"' not in text:
    text = text.replace(
        '#include "surrealwidgets/core/resourcedata.h"\n',
        '#include "surrealwidgets/core/resourcedata.h"\n#include "flipendo_sd_root.h"\n',
        1,
    )
    p.write_text(text)
rewrite(p, [
    ('"sdmc:/switch/flipendo/fonts/DejaVuSans.ttf"', 'FLIPENDO_SD_ROOT "/fonts/DejaVuSans.ttf"'),
    ('"sdmc:/switch/flipendo/fonts/DejaVuSansMono.ttf"', 'FLIPENDO_SD_ROOT "/fonts/DejaVuSansMono.ttf"'),
])

p = engine / "SurrealWidgets/src/window/switch/switch_display_window.cpp"
text = p.read_text()
old = '''		if (R_SUCCEEDED(hidSetTouchScreenOutputRanges(PixelWidth, PixelHeight)))
		{
			TouchRangeWidth = PixelWidth;
			TouchRangeHeight = PixelHeight;
		}'''
new = '''#if defined(FLIPENDO_SWITCH1)
		TouchRangeWidth = 1280;
		TouchRangeHeight = 720;
#else
		if (R_SUCCEEDED(hidSetTouchScreenOutputRanges(PixelWidth, PixelHeight)))
		{
			TouchRangeWidth = PixelWidth;
			TouchRangeHeight = PixelHeight;
		}
#endif'''
if "FLIPENDO_SWITCH1" in text and "TouchRangeWidth = 1280;" in text:
    print(f"overlay already {p.relative_to(root)}")
elif old in text:
    p.write_text(text.replace(old, new, 1))
    print(f"overlay {p.relative_to(root)}")
else:
    raise SystemExit(f"{p}: touch-range block not found")

p = engine / "CMakeLists.txt"
text = p.read_text()
old = '\tset(SURREALCOMMON_LIBS ${SURREALCOMMON_LIBS} OpenAL::OpenAL vulkan nx)'
new = '''\tif(FLIPENDO_SWITCH1)
		set(_flipendo_root "${CMAKE_CURRENT_SOURCE_DIR}/../..")
		get_filename_component(_flipendo_root "${_flipendo_root}" ABSOLUTE)
		set(_nvk_lib "${_flipendo_root}/third_party/turbo-switch-vulkan/lib/libvulkan.a")
		if(NOT EXISTS "${_nvk_lib}")
			message(FATAL_ERROR "Switch 1 Vulkan ICD missing: ${_nvk_lib}")
		endif()
		set(SURREALCOMMON_LIBS ${SURREALCOMMON_LIBS} OpenAL::OpenAL
			-Wl,--start-group ${_nvk_lib} expat zstd z nx -Wl,--end-group)
	else()
		set(SURREALCOMMON_LIBS ${SURREALCOMMON_LIBS} OpenAL::OpenAL vulkan nx)
	endif()'''
if "turbo-switch-vulkan/lib/libvulkan.a" in text:
    print(f"overlay already {p.relative_to(root)} vulkan link")
elif old in text:
    text = text.replace(old, new, 1)
    p.write_text(text)
    print(f"overlay {p.relative_to(root)} vulkan link")
else:
    raise SystemExit("CMakeLists.txt vulkan link line not found")

text = p.read_text()
marker = "if(FLIPENDO_SWITCH1)\n\tget_filename_component(_flipendo_root"
if marker not in text:
    needle = "add_executable(SurrealEngine WIN32 MACOSX_BUNDLE ${SURREALENGINE_SOURCES})\n"
    insert = needle + '''if(FLIPENDO_SWITCH1)
	get_filename_component(_flipendo_root "${CMAKE_CURRENT_SOURCE_DIR}/../.." ABSOLUTE)
	target_sources(SurrealEngine PRIVATE
		"${_flipendo_root}/third_party/turbo-switch-vulkan/stubs/switch_elf_stubs.c"
		"${_flipendo_root}/tools/switch/nvk_compat.c"
		"${_flipendo_root}/src/switch1_applet_gate.cpp"
		"${_flipendo_root}/src/switch1_frame_timing.cpp")
	target_link_options(SurrealEngine PRIVATE -Wl,-u,vkGetInstanceProcAddr -Wl,-u,vk_icdGetInstanceProcAddr)
endif()
'''
    if needle not in text:
        raise SystemExit("SurrealEngine executable line not found")
    p.write_text(text.replace(needle, insert, 1))
    print(f"overlay {p.relative_to(root)} nvk sources")
elif "src/switch1_frame_timing.cpp" not in text:
    old_src = '"${_flipendo_root}/src/switch1_applet_gate.cpp")'
    new_src = '"${_flipendo_root}/src/switch1_applet_gate.cpp"\n\t\t"${_flipendo_root}/src/switch1_frame_timing.cpp")'
    if old_src not in text:
        old_src = '"${_flipendo_root}/tools/switch/nvk_compat.c")'
        new_src = '"${_flipendo_root}/tools/switch/nvk_compat.c"\n\t\t"${_flipendo_root}/src/switch1_applet_gate.cpp"\n\t\t"${_flipendo_root}/src/switch1_frame_timing.cpp")'
    if old_src not in text:
        raise SystemExit("SurrealEngine nvk sources block missing applet gate path")
    p.write_text(text.replace(old_src, new_src, 1))
    print(f"overlay {p.relative_to(root)} applet gate")
else:
    print(f"overlay already {p.relative_to(root)} nvk sources")

p = engine / "SurrealEngine/GameApp.cpp"
text = p.read_text()
if "Switch1BoostClocks" in text:
    print(f"overlay already {p.relative_to(root)} applet gate")
elif "Switch1RequireTitleLaunch" in text:
    text = text.replace(
        "\tif (!Switch1RequireTitleLaunch())\n\t\treturn 0;\n",
        "\tif (!Switch1RequireTitleLaunch())\n\t\treturn 0;\n\tSwitch1BoostClocks();\n",
        1,
    )
    p.write_text(text)
    print(f"overlay {p.relative_to(root)} clocks")
else:
    old = '''#include <surrealwidgets/switch_startup_log.h>

int GameApp::main(Array<std::string> args)
{
	SwitchStartupOpen();
	SwitchStartupInstallCrashHandlers();
	SwitchStartupBegin("entry");
	SwitchStartupOk("entry");

	SwitchStartupBegin("PK3");
'''
    new = '''#include <surrealwidgets/switch_startup_log.h>
#if defined(FLIPENDO_SWITCH1)
#include "switch1_applet_gate.h"
#endif

int GameApp::main(Array<std::string> args)
{
	SwitchStartupOpen();
	SwitchStartupInstallCrashHandlers();
	SwitchStartupBegin("entry");
	SwitchStartupOk("entry");

#if defined(FLIPENDO_SWITCH1)
	if (!Switch1RequireTitleLaunch())
		return 0;
	Switch1BoostClocks();
#endif

	SwitchStartupBegin("PK3");
'''
    if old not in text:
        raise SystemExit("GameApp.cpp entry block not found for applet gate")
    p.write_text(text.replace(old, new, 1))
    print(f"overlay {p.relative_to(root)} applet gate")

# This toolchain's __xpg_strerror_r ignores errno and always returns "error",
# so a std::system_error reaches the fatal window as the bare word error.
# Log the dynamic type and, for system_error, the numeric code.
p = engine / "SurrealEngine/GameApp.cpp"
text = p.read_text()
if "FAIL exception-type" not in text:
    if "#include <system_error>" not in text:
        text = text.replace("#include <stdexcept>\n", "#include <stdexcept>\n#include <system_error>\n#include <typeinfo>\n", 1)
    old_catch = '''	catch (const std::exception& e)
	{
		SwitchStartupFail("exception", e.what());
'''
    new_catch = '''	catch (const std::exception& e)
	{
		SwitchStartupLog("FAIL exception-type %s", typeid(e).name());
		if (const std::system_error* sys = dynamic_cast<const std::system_error*>(&e))
			SwitchStartupLog("FAIL exception-code %d", sys->code().value());
		SwitchStartupFail("exception", e.what());
'''
    if old_catch not in text:
        raise SystemExit("GameApp.cpp exception catch not found for diagnostic")
    p.write_text(text.replace(old_catch, new_catch, 1))
    print(f"overlay {p.relative_to(root)} exception diagnostic")
else:
    print(f"overlay already {p.relative_to(root)} exception diagnostic")


p = engine / "SurrealGPU/CMakeLists.txt"
text = p.read_text()
old = "\tset(SURREALGPU_LIBS ${CMAKE_DL_LIBS})"
new = """\tif(FLIPENDO_SWITCH1)
		set(SURREALGPU_LIBS)
	else()
		set(SURREALGPU_LIBS ${CMAKE_DL_LIBS})
	endif()"""
if "if(FLIPENDO_SWITCH1)\n\t\tset(SURREALGPU_LIBS)" in text:
    print(f"overlay already {p.relative_to(root)} no libdl")
elif old in text:
    p.write_text(text.replace(old, new, 1))
    print(f"overlay {p.relative_to(root)} no libdl")
else:
    raise SystemExit("SurrealGPU CMakeLists.txt dl libs line not found")

# HP1 wall-aim: VisibleActors FastLineCheck, held-aim timing on the FPS overlay.
p = engine / "SurrealEngine/VM/Iterator.cpp"
text = p.read_text()
if "ModelFastLineCheck" in text and "HeldAimNoteVisible" in text:
    print(f"overlay already {p.relative_to(root)} visibleactors")
else:
    if '#include "knowwonder/KWCheck.h"' not in text:
        needle = '#include "Packages/Engine/Actors/Info/ULevelInfo.h"\n'
        insert = needle + '#include "knowwonder/KWCheck.h"\n#include "knowwonder/KW.h"\n'
        if needle not in text:
            raise SystemExit("Iterator.cpp include block not found")
        text = text.replace(needle, insert, 1)
    if "#include <chrono>" not in text:
        text = text.replace("#include <algorithm>\n", "#include <algorithm>\n#include <chrono>\n", 1)
    old = '''VisibleActorsIterator::VisibleActorsIterator(UActor* Caller, UObject* BaseClass, UObject** Actor, float Radius, const vec3& Location) : BaseClass(BaseClass), Actor(Actor), Radius(Radius), Location(Location)
{
	double sqrRadius = Radius * Radius;
	for (auto levelActor : engine->Level->Actors)
	{
		// Our checks:
		// * Whether the actor we're dealing with is not hidden and is the class of BaseClass
		// * Then whether the distance of the actor from our given Location is no more than Radius
		// * A zero Radius means infinite range (To do: is this actually true? Seems expensive!)
		if (levelActor && !levelActor->bHidden() && levelActor->IsA(BaseClass->Name))
		{
			vec3 d = levelActor->Location() - Location;
			if ((Radius == 0.0f || dot(d, d) <= sqrRadius) && Caller->FastTrace(levelActor->Location(), Location))
				VisibleActors.push_back(levelActor);
		}
	}

	iterator = VisibleActors.begin();
}'''
    new = '''VisibleActorsIterator::VisibleActorsIterator(UActor* Caller, UObject* BaseClass, UObject** Actor, float Radius, const vec3& Location) : BaseClass(BaseClass), Actor(Actor), Radius(Radius), Location(Location)
{
	double sqrRadius = Radius * Radius;
#if defined(FLIPENDO_SWITCH1)
	const auto visStart = std::chrono::steady_clock::now();
	int visChecks = 0;
	const bool hp1Visible = engine->LaunchInfo.IsHarryPotter1();
	UModel* worldModel = (Caller && Caller->XLevel()) ? Caller->XLevel()->Model : nullptr;
#endif
	for (auto levelActor : engine->Level->Actors)
	{
		// Our checks:
		// * Whether the actor we're dealing with is not hidden and is the class of BaseClass
		// * Then whether the distance of the actor from our given Location is no more than Radius
		// * A zero Radius means infinite range (To do: is this actually true? Seems expensive!)
		if (levelActor && !levelActor->bHidden() && levelActor->IsA(BaseClass->Name))
		{
			vec3 d = levelActor->Location() - Location;
			if (Radius == 0.0f || dot(d, d) <= sqrRadius)
			{
				// HP1 VisibleActors uses UModel::FastLineCheck, a BSP line that ignores movers.
				// FastTrace walks the collision hash and tests blocking actors once per actor.
				// Harry.ExtendTarget runs this iterator with radius 0 while the cast is held and
				// the aim ray hits the wall, because TraceActors leaves out the level hit.
				bool visible = false;
#if defined(FLIPENDO_SWITCH1)
				visChecks++;
				if (hp1Visible)
					visible = worldModel && KW::ModelFastLineCheck(worldModel, levelActor->Location(), Location);
				else
#endif
					visible = Caller->FastTrace(levelActor->Location(), Location);
				if (visible)
					VisibleActors.push_back(levelActor);
			}
		}
	}
#if defined(FLIPENDO_SWITCH1)
	if (Caller && Caller->GetStateName() == "playeraiming")
	{
		const float visMs = std::chrono::duration<float, std::milli>(std::chrono::steady_clock::now() - visStart).count();
		KW::HeldAimNoteVisible(visMs, visChecks);
	}
#endif

	iterator = VisibleActors.begin();
}'''
    if old not in text:
        raise SystemExit("Iterator.cpp VisibleActors block not found")
    p.write_text(text.replace(old, new, 1))
    print(f"overlay {p.relative_to(root)} visibleactors")

p = engine / "SurrealEngine/Render/RenderCanvas.cpp"
text = p.read_text()
if "HeldAimPresent" in text:
    print(f"overlay already {p.relative_to(root)} aim timing")
else:
    old = '''	if (ms > 250.0f)
		ms = 250.0f;

	if (ms > 0.0f)'''
    new = '''	if (ms > 250.0f)
		ms = 250.0f;

#if defined(FLIPENDO_SWITCH1)
	{
		bool aiming = engine->viewport && engine->viewport->Actor() &&
			engine->viewport->Actor()->GetStateName() == "playeraiming";
		KW::HeldAimPresent(aiming, ms);
	}
#endif

	if (ms > 0.0f)'''
    if old not in text:
        raise SystemExit("RenderCanvas.cpp frame timing block not found")
    text = text.replace(old, new, 1)
    old = "	const float panelH = 10.0f + textH * 2.0f + 8.0f + graphH + 6.0f;"
    new = """	const float panelH = 10.0f + textH * 2.0f + 8.0f + graphH + 6.0f
#if defined(FLIPENDO_SWITCH1)
		+ (KW::HeldAimActive() ? (textH + 2.0f) : 0.0f)
#endif
		;"""
    if old not in text:
        raise SystemExit("RenderCanvas.cpp panel height not found")
    text = text.replace(old, new, 1)
    old = '''	drawDigits(fpsText, panelX + 6.0f, panelY + 4.0f, vec4(1.0f, 1.0f, 0.35f, 1.0f));
	drawDigits(msText, panelX + 6.0f, panelY + 4.0f + textH + 2.0f, vec4(1.0f, 1.0f, 1.0f, 1.0f));'''
    new = '''	drawDigits(fpsText, panelX + 6.0f, panelY + 4.0f, vec4(1.0f, 1.0f, 0.35f, 1.0f));
	drawDigits(msText, panelX + 6.0f, panelY + 4.0f + textH + 2.0f, vec4(1.0f, 1.0f, 1.0f, 1.0f));
#if defined(FLIPENDO_SWITCH1)
	if (KW::HeldAimActive())
	{
		char aimText[32];
		std::snprintf(aimText, sizeof(aimText), "%.1f", KW::HeldAimVisibleMs());
		drawDigits(aimText, panelX + 6.0f, graphY + graphH + 2.0f, vec4(1.0f, 0.85f, 0.2f, 1.0f));
	}
#endif'''
    if old not in text:
        raise SystemExit("RenderCanvas.cpp FPS digits not found")
    text = text.replace(old, new, 1)
    p.write_text(text)
    print(f"overlay {p.relative_to(root)} aim timing")

# Outdoor LEV_TUT3: open views accept far more BSP surfaces than a wall-facing view.
# Keep the castle. These only remove wasted Switch 1 work.

p = engine / "SurrealEngine/Render/BspClipper.cpp"
text = p.read_text()
old = """\t\tfor (int j = 0; j < numclipdistances; j++)
			needsclipping = needsclipping || clipd[i];"""
new = """\t\tfor (int j = 0; j < numclipdistances; j++)
			needsclipping = needsclipping || clipd[j] < 0.0f;"""
if "needsclipping = needsclipping || clipd[j] < 0.0f;" in text:
    print(f"overlay already {p.relative_to(root)} clip test")
elif old in text:
    p.write_text(text.replace(old, new, 1))
    print(f"overlay {p.relative_to(root)} clip test")
else:
    raise SystemExit("BspClipper.cpp NOSSE clip test not found")

p = engine / "SurrealEngine/Render/VisibleFrame.cpp"
text = p.read_text()
old = """\tif (engine->LaunchInfo.IsKnowWonder())
\t\tKW::UpdateActorShadows(this);"""
new = """\tif (engine->LaunchInfo.IsKnowWonder()
#if defined(FLIPENDO_SWITCH1)
\t\t&& PortalDepth == 0
#endif
\t\t)
\t\tKW::UpdateActorShadows(this);"""
if "PortalDepth == 0" in text and "UpdateActorShadows" in text:
    print(f"overlay already {p.relative_to(root)} portal shadows")
elif old in text:
    p.write_text(text.replace(old, new, 1))
    print(f"overlay {p.relative_to(root)} portal shadows")
else:
    raise SystemExit("VisibleFrame.cpp shadow update not found")

p = engine / "SurrealEngine/Light/LightSystem.h"
text = p.read_text()
old = "\tLightActorTree LightTree;\n};"
new = """\tLightActorTree LightTree;
#if defined(FLIPENDO_SWITCH1)
\tbool HasDynamicBspLight = false;
#endif
};"""
if "HasDynamicBspLight" in text:
    print(f"overlay already {p.relative_to(root)} dynamic light flag")
elif old in text:
    p.write_text(text.replace(old, new, 1))
    print(f"overlay {p.relative_to(root)} dynamic light flag")
else:
    raise SystemExit("LightSystem.h LightTree member not found")

p = engine / "SurrealEngine/Light/LightSystem.cpp"
text = p.read_text()
old = "\tLightTree.Lights.clear();\n"
new = """\tLightTree.Lights.clear();
#if defined(FLIPENDO_SWITCH1)
\tHasDynamicBspLight = false;
#endif
"""
if "HasDynamicBspLight = false;" in text:
    print(f"overlay already {p.relative_to(root)} dynamic light reset")
elif old in text:
    text = text.replace(old, new, 1)
else:
    raise SystemExit("LightSystem.cpp light list clear not found")
old = "\t\tLightTree.Lights.push_back(actor);\n"
new = """\t\tLightTree.Lights.push_back(actor);
#if defined(FLIPENDO_SWITCH1)
\t\tif (!actor->bStatic() && !actor->bNoDelete())
\t\t\tHasDynamicBspLight = true;
#endif
"""
if "HasDynamicBspLight = true;" in text:
    print(f"overlay already {p.relative_to(root)} dynamic light mark")
elif old in text:
    text = text.replace(old, new, 1)
    p.write_text(text)
    print(f"overlay {p.relative_to(root)} dynamic light mark")
else:
    raise SystemExit("LightSystem.cpp light push not found")

p = engine / "SurrealEngine/Light/LightSystem_Light.cpp"
text = p.read_text()
old = """\t\t// Look at all lights potentially touching the surface. They go into our dynamic light list:

\t\tLightTree.CollectLights(worldLocation, radius);
\t\tfor (UActor* light : LightTree.CollectedLights)
\t\t{
\t\t\tif (light->Light.LightmapCheckCounter != checkCounter)
\t\t\t{
\t\t\t\tlight->Light.LightmapCheckCounter = checkCounter;
\t\t\t\tif (!light->bStatic() && !light->bNoDelete() && light->bSpecialLit() == specialLit)
\t\t\t\t{
#if defined(FLIPENDO_SWITCH2)
\t\t\t\t\t// Spawned spell projectiles are Transient and carry a moving LT_Steady light.
\t\t\t\t\t// Rebuilding every nearby BSP lightmap for that light is the per-cast hitch.
\t\t\t\t\tif (AllFlags(light->Flags, ObjectFlags::Transient))
\t\t\t\t\t\tcontinue;
#endif
\t\t\t\t\tCheckLight(light);
\t\t\t\t\tlastDynamicUpdate = std::max(lastDynamicUpdate, light->Light.LastUpdate);
\t\t\t\t\tTempDynLightList.push_back(light);
\t\t\t\t}
\t\t\t}
\t\t}"""
new = """\t\t// Look at all lights potentially touching the surface. They go into our dynamic light list:
\t\t// LEV_TUT3's placed lights are static, and Switch 1 already leaves Transient spell lights
\t\t// out of the tree. Walking that tree once per visible surface finds nothing to add.
#if defined(FLIPENDO_SWITCH1)
\t\tif (HasDynamicBspLight)
#endif
\t\t{
\t\tLightTree.CollectLights(worldLocation, radius);
\t\tfor (UActor* light : LightTree.CollectedLights)
\t\t{
\t\t\tif (light->Light.LightmapCheckCounter != checkCounter)
\t\t\t{
\t\t\t\tlight->Light.LightmapCheckCounter = checkCounter;
\t\t\t\tif (!light->bStatic() && !light->bNoDelete() && light->bSpecialLit() == specialLit)
\t\t\t\t{
#if defined(FLIPENDO_SWITCH2)
\t\t\t\t\t// Spawned spell projectiles are Transient and carry a moving LT_Steady light.
\t\t\t\t\t// Rebuilding every nearby BSP lightmap for that light is the per-cast hitch.
\t\t\t\t\tif (AllFlags(light->Flags, ObjectFlags::Transient))
\t\t\t\t\t\tcontinue;
#endif
\t\t\t\t\tCheckLight(light);
\t\t\t\t\tlastDynamicUpdate = std::max(lastDynamicUpdate, light->Light.LastUpdate);
\t\t\t\t\tTempDynLightList.push_back(light);
\t\t\t\t}
\t\t\t}
\t\t}
\t\t}"""
if "if (HasDynamicBspLight)" in text:
    print(f"overlay already {p.relative_to(root)} static lightmap collect")
elif old in text:
    p.write_text(text.replace(old, new, 1))
    print(f"overlay {p.relative_to(root)} static lightmap collect")
else:
    raise SystemExit("LightSystem_Light.cpp dynamic collect block not found")

# DrawSpan used to advance after a merge. The next gap on that scanline was
# left open, so outdoor surfaces behind a nearer wall stayed visible.
p = engine / "SurrealEngine/Render/BspClipper.cpp"
text = p.read_text()
old = """\tbool collect = CollectSpans;
\tbool visible = false;
\tfor (size_t pos = 0; pos < line.size(); pos++)
\t{
\t\tClipSpan& span = line[pos];
\t\tClipSpan& nextspan = line[pos + 1];

\t\tint16_t left = span.x1;
\t\tif (left >= x1)
\t\t\tbreak;
\t\tint16_t right = nextspan.x0;

\t\tleft = std::max(left, x0);
\t\tright = std::min(right, x1);
\t\tif (left < right)
\t\t{
\t\t\tvisible = true;

\t\t\tif (collect)
\t\t\t{
\t\t\t\tPortalSpan portalSpan;
\t\t\t\tportalSpan.x0 = left;
\t\t\t\tportalSpan.x1 = right;
\t\t\t\tportalSpan.y = y;
\t\t\t\tVisibleSpans.push_back(portalSpan);
\t\t\t}

\t\t\tif (left == span.x1)
\t\t\t{
\t\t\t\tspan.x1 = right;
\t\t\t\tif (span.x1 == nextspan.x0)
\t\t\t\t{
\t\t\t\t\tspan.x1 = nextspan.x1;
\t\t\t\t\tline.erase(line.begin() + pos + 1);
\t\t\t\t}
\t\t\t}
\t\t\telse if (right == nextspan.x0)
\t\t\t{
\t\t\t\tnextspan.x0 = left;
\t\t\t\tif (span.x1 == nextspan.x0)
\t\t\t\t{
\t\t\t\t\tspan.x1 = nextspan.x1;
\t\t\t\t\tline.erase(line.begin() + pos + 1);
\t\t\t\t}
\t\t\t}
\t\t\telse
\t\t\t{
\t\t\t\tpos++;
\t\t\t\tClipSpan span;
\t\t\t\tspan.x0 = left;
\t\t\t\tspan.x1 = right;
\t\t\t\tline.insert(line.begin() + pos, span);
\t\t\t}
\t\t}
\t}
"""
new = """\tbool collect = CollectSpans;
\tbool visible = false;
\t// Recheck this span after a merge. Advancing skipped the gap that had just
\t// become adjacent, and a farther surface was accepted through that gap.
\tsize_t pos = 0;
\twhile (pos + 1 < line.size())
\t{
\t\tClipSpan& span = line[pos];
\t\tClipSpan& nextspan = line[pos + 1];

\t\tint16_t left = span.x1;
\t\tif (left >= x1)
\t\t\tbreak;
\t\tint16_t right = nextspan.x0;

\t\tleft = std::max(left, x0);
\t\tright = std::min(right, x1);
\t\tif (left < right)
\t\t{
\t\t\tvisible = true;

\t\t\tif (collect)
\t\t\t{
\t\t\t\tPortalSpan portalSpan;
\t\t\t\tportalSpan.x0 = left;
\t\t\t\tportalSpan.x1 = right;
\t\t\t\tportalSpan.y = y;
\t\t\t\tVisibleSpans.push_back(portalSpan);
\t\t\t}

\t\t\tbool merged = false;
\t\t\tif (left == span.x1)
\t\t\t{
\t\t\t\tspan.x1 = right;
\t\t\t\tif (span.x1 == nextspan.x0)
\t\t\t\t{
\t\t\t\t\tspan.x1 = nextspan.x1;
\t\t\t\t\tline.erase(line.begin() + pos + 1);
\t\t\t\t\tmerged = true;
\t\t\t\t}
\t\t\t}
\t\t\telse if (right == nextspan.x0)
\t\t\t{
\t\t\t\tnextspan.x0 = left;
\t\t\t\tif (span.x1 == nextspan.x0)
\t\t\t\t{
\t\t\t\t\tspan.x1 = nextspan.x1;
\t\t\t\t\tline.erase(line.begin() + pos + 1);
\t\t\t\t\tmerged = true;
\t\t\t\t}
\t\t\t}
\t\t\telse
\t\t\t{
\t\t\t\tpos++;
\t\t\t\tClipSpan inserted;
\t\t\t\tinserted.x0 = left;
\t\t\t\tinserted.x1 = right;
\t\t\t\tline.insert(line.begin() + pos, inserted);
\t\t\t}
\t\t\tif (merged)
\t\t\t\tcontinue;
\t\t}
\t\tpos++;
\t}
"""
if "Recheck this span after a merge." in text:
    print(f"overlay already {p.relative_to(root)} span merge")
elif old in text:
    text = text.replace(old, new, 1)
    p.write_text(text)
    print(f"overlay {p.relative_to(root)} span merge")
else:
    raise SystemExit("BspClipper.cpp DrawSpan loop not found")

text = p.read_text()
if '#include <cmath>' not in text:
    text = text.replace('#include "Math/bbox.h"\n', '#include "Math/bbox.h"\n#include <cmath>\n', 1)
old = """bool BspClipper::DrawClippedTriangle(const vec4* const* vertices, bool solid)
{
	// Sort vertices by Y position
"""
new = """bool BspClipper::DrawClippedTriangle(const vec4* const* vertices, bool solid)
{
	// A triangle whose screen box is already covered cannot add a visible pixel.
	float minx = vertices[0]->x, maxx = vertices[0]->x;
	float miny = vertices[0]->y, maxy = vertices[0]->y;
	for (int i = 1; i < 3; i++)
	{
		minx = std::min(minx, vertices[i]->x);
		maxx = std::max(maxx, vertices[i]->x);
		miny = std::min(miny, vertices[i]->y);
		maxy = std::max(maxy, vertices[i]->y);
	}
	int bx0 = std::max((int)std::floor(minx) - 1, 0);
	int bx1 = std::min((int)std::ceil(maxx) + 1, ViewportWidth);
	int by0 = std::max((int)std::floor(miny) - 1, 0);
	int by1 = std::min((int)std::ceil(maxy) + 1, ViewportHeight);
	if (bx0 >= bx1 || by0 >= by1)
		return false;
	bool boxVisible = false;
	for (int y = by0; y < by1; y++)
	{
		if (IsVisible((int16_t)y, (int16_t)bx0, (int16_t)bx1))
		{
			boxVisible = true;
			break;
		}
	}
	if (!boxVisible)
		return false;

	// Sort vertices by Y position
"""
if "screen box is already covered" in text:
    print(f"overlay already {p.relative_to(root)} hidden triangle reject")
elif old in text:
    p.write_text(text.replace(old, new, 1))
    print(f"overlay {p.relative_to(root)} hidden triangle reject")
else:
    raise SystemExit("BspClipper.cpp DrawClippedTriangle not found")

# LEV2_FIRE1 open hut yard: fake-backdrop faces append about 14700 overlapping
# sky spans, and sorting that list every frame is CPU the sky pass does not need.
# Merge each scanline to the union Setup already expects. Hut, trees, and particles stay.
p = engine / "SurrealEngine/Render/VisibleFrame.cpp"
text = p.read_text()
helper = '''static void MergePortalSpans(Array<PortalSpan>& spans)
{
	if (spans.empty())
		return;

	int maxY = 0;
	for (const PortalSpan& span : spans)
	{
		if (span.y > maxY)
			maxY = (int)span.y;
	}

	auto sortAndMerge = [&]()
	{
		std::sort(spans.begin(), spans.end(), [](const PortalSpan& a, const PortalSpan& b) { return a.y != b.y ? a.y < b.y : a.x0 < b.x0; });
		size_t merged = 0;
		for (size_t i = 0; i < spans.size(); i++)
		{
			const PortalSpan span = spans[i];
			if (merged > 0 && spans[merged - 1].y == span.y && span.x0 <= spans[merged - 1].x1)
			{
				if (span.x1 > spans[merged - 1].x1)
					spans[merged - 1].x1 = span.x1;
			}
			else
			{
				spans[merged++] = span;
			}
		}
		spans.resize(merged);
	};

	if (maxY < 0 || maxY > 4096)
	{
		sortAndMerge();
		return;
	}

	thread_local std::vector<std::vector<PortalSpan>> lines;
	if ((int)lines.size() <= maxY)
		lines.resize(maxY + 1);
	for (int y = 0; y <= maxY; y++)
		lines[y].clear();

	for (const PortalSpan& span : spans)
	{
		if (span.y >= 0)
			lines[(int)span.y].push_back(span);
	}

	spans.clear();
	for (int y = 0; y <= maxY; y++)
	{
		std::vector<PortalSpan>& line = lines[y];
		if (line.empty())
			continue;
		std::sort(line.begin(), line.end(), [](const PortalSpan& a, const PortalSpan& b) { return a.x0 < b.x0; });
		PortalSpan cur = line[0];
		for (size_t i = 1; i < line.size(); i++)
		{
			if (line[i].x0 <= cur.x1)
			{
				if (line[i].x1 > cur.x1)
					cur.x1 = line[i].x1;
			}
			else
			{
				spans.push_back(cur);
				cur = line[i];
			}
		}
		spans.push_back(cur);
	}
}

'''
old = """void VisibleFrame::DrawPortals()
{"""
new = helper + """void VisibleFrame::DrawPortals()
{"""
if "MergePortalSpans" in text:
    print(f"overlay already {p.relative_to(root)} portal span merge")
elif old in text:
    text = text.replace(old, new, 1)
    old_sort = """		// BspClipper requires the visible spans list to be sorted
		std::sort(portal.Spans.begin(), portal.Spans.end(), [](const PortalSpan& a, const PortalSpan& b) { return a.y != b.y ? a.y < b.y: a.x0 < b.x0; });"""
    new_sort = """		// Setup walks portal spans as sorted, disjoint gaps. Fake-backdrop
		// faces append overlapping spans, so merge each scanline to that union.
		MergePortalSpans(portal.Spans);"""
    if old_sort not in text:
        raise SystemExit("VisibleFrame.cpp portal span sort not found")
    p.write_text(text.replace(old_sort, new_sort, 1))
    print(f"overlay {p.relative_to(root)} portal span merge")
else:
    raise SystemExit("VisibleFrame.cpp DrawPortals not found")

# Switch frame split for the next hardware run. Host milliseconds are not the Switch cost.
def hook(path, needle, insert, marker):
    text = path.read_text()
    if marker in text:
        print(f"overlay already {path.relative_to(root)} {marker}")
        return
    if needle not in text:
        raise SystemExit(f"{path}: missing timing hook point for {marker}")
    path.write_text(text.replace(needle, insert, 1))
    print(f"overlay {path.relative_to(root)} {marker}")

p = engine / "CMakeLists.txt"
text = p.read_text()
if "src/switch1_frame_timing.cpp" not in text:
    old = '"${_flipendo_root}/src/switch1_applet_gate.cpp")'
    new = '"${_flipendo_root}/src/switch1_applet_gate.cpp"\n\t\t"${_flipendo_root}/src/switch1_frame_timing.cpp")'
    if old not in text:
        raise SystemExit("CMakeLists.txt missing applet gate source for frame timing")
    p.write_text(text.replace(old, new, 1))
    print(f"overlay {p.relative_to(root)} frame timing source")
else:
    print(f"overlay already {p.relative_to(root)} frame timing source")

hook(
    engine / "SurrealEngine/Engine.cpp",
    '#include <surrealwidgets/switch_startup_log.h>\n',
    '#include <surrealwidgets/switch_startup_log.h>\n#if defined(FLIPENDO_SWITCH1)\n#include "switch1_frame_timing.h"\n#endif\n',
    "switch1_frame_timing.h",
)
hook(
    engine / "SurrealEngine/Engine.cpp",
    "\t\t\t\tLevel->Tick(stepElapsed, m_GamePaused);\n",
    """#if defined(FLIPENDO_SWITCH1)
				Switch1TimingHoldClocks();
				const double switch1Tick0 = Switch1TimingNow();
#endif
				Level->Tick(stepElapsed, m_GamePaused);
#if defined(FLIPENDO_SWITCH1)
				Switch1TimingTick(Switch1TimingNow() - switch1Tick0);
#endif
""",
    "Switch1TimingTick",
)
hook(
    engine / "SurrealEngine/Engine.cpp",
    """#if defined(FLIPENDO_SWITCH1)
				const double switch1Tick0 = Switch1TimingNow();
#endif
				Level->Tick(stepElapsed, m_GamePaused);""",
    """#if defined(FLIPENDO_SWITCH1)
				Switch1TimingHoldClocks();
				const double switch1Tick0 = Switch1TimingNow();
#endif
				Level->Tick(stepElapsed, m_GamePaused);""",
    "Switch1TimingHoldClocks",
)
hook(
    engine / "SurrealEngine/Engine.cpp",
    "\t\tUpdateAudio();\n",
    """#if defined(FLIPENDO_SWITCH1)
		const double switch1Audio0 = Switch1TimingNow();
#endif
		UpdateAudio();
#if defined(FLIPENDO_SWITCH1)
		Switch1TimingAudio(Switch1TimingNow() - switch1Audio0);
#endif
""",
    "Switch1TimingAudio",
)

hook(
    engine / "SurrealEngine/Render/VisibleFrame.cpp",
    '#include "HP2.h"\n',
    '#include "HP2.h"\n#include "Packages/Core/UClass.h"\n#if defined(FLIPENDO_SWITCH1)\n#include "switch1_frame_timing.h"\n#endif\n',
    "switch1_frame_timing.h",
)
hook(
    engine / "SurrealEngine/Render/VisibleFrame.cpp",
    "void VisibleFrame::Process(const vec3& location, const mat4& worldToView, const Coords& viewRotation, bool mirrorFlag, int portalDepth, const Array<PortalSpan>& portalSpans, const vec4& portalPlane)\n{\n",
    """void VisibleFrame::Process(const vec3& location, const mat4& worldToView, const Coords& viewRotation, bool mirrorFlag, int portalDepth, const Array<PortalSpan>& portalSpans, const vec4& portalPlane)
{
#if defined(FLIPENDO_SWITCH1)
	const double switch1Process0 = Switch1TimingNow();
#endif
""",
    "switch1Process0",
)
hook(
    engine / "SurrealEngine/Render/VisibleFrame.cpp",
    "\tProcessNode(&engine->Level->Model->Nodes[0]);\n}\n",
    """\tProcessNode(&engine->Level->Model->Nodes[0]);
#if defined(FLIPENDO_SWITCH1)
	Switch1TimingProcess(PortalDepth, Switch1TimingNow() - switch1Process0, (int)OpaqueNodes.size(), Clipper.numSurfs, Clipper.numTris);
#endif
}
""",
    "Switch1TimingProcess",
)
hook(
    engine / "SurrealEngine/Render/VisibleFrame.cpp",
    """void VisibleFrame::Draw()
{
	DrawPortals();
	DrawOpaqueNodes();
	DrawOpaqueActors();
	SortTranslucent();
	DrawTranslucent();
}
""",
    """void VisibleFrame::Draw()
{
#if defined(FLIPENDO_SWITCH1)
	const double switch1Draw0 = Switch1TimingNow();
#endif
	DrawPortals();
#if defined(FLIPENDO_SWITCH1)
	const double switch1Draw1 = Switch1TimingNow();
#endif
	DrawOpaqueNodes();
#if defined(FLIPENDO_SWITCH1)
	const double switch1Draw2 = Switch1TimingNow();
#endif
	DrawOpaqueActors();
#if defined(FLIPENDO_SWITCH1)
	const double switch1Draw3 = Switch1TimingNow();
#endif
	SortTranslucent();
	DrawTranslucent();
#if defined(FLIPENDO_SWITCH1)
	if (PortalDepth == 0)
	{
		Switch1TimingSky(switch1Draw1 - switch1Draw0);
		Switch1TimingNodes(switch1Draw2 - switch1Draw1);
		Switch1TimingActors(switch1Draw3 - switch1Draw2);
		Switch1TimingTrans(Switch1TimingNow() - switch1Draw3);
	}
#endif
}
""",
    "Switch1TimingSky",
)
hook(
    engine / "SurrealEngine/Render/VisibleFrame.cpp",
    """	for (VisibleActor& actor : Actors)
		actor.DrawOpaque(this);
""",
    """	for (VisibleActor& actor : Actors)
	{
#if defined(FLIPENDO_SWITCH1)
		bool foliage = false;
		if (actor.Actor && actor.Actor->Class)
		{
			const std::string& cls = actor.Actor->Class->Name.ToString();
			foliage = cls.find("TreeSprite") != std::string::npos || cls.find("Bush") != std::string::npos;
		}
		Switch1TimingFoliage(foliage);
#endif
		actor.DrawOpaque(this);
	}
""",
    "Switch1TimingFoliage",
)

hook(
    engine / "SurrealEngine/Render/VisibleNode.cpp",
    '#include "Packages/Engine/Actors/Info/ULevelInfo.h"\n',
    '#include "Packages/Engine/Actors/Info/ULevelInfo.h"\n#if defined(FLIPENDO_SWITCH1)\n#include "switch1_frame_timing.h"\n#endif\n',
    "switch1_frame_timing.h",
)
hook(
    engine / "SurrealEngine/Render/VisibleNode.cpp",
    "\tif ((PolyFlags & PF_Unlit) == 0)\n\t\tlightmap = engine->Level->Light.GetLevelLightmap(surface, zoneActor, model);\n",
    """	if ((PolyFlags & PF_Unlit) == 0)
	{
#if defined(FLIPENDO_SWITCH1)
		const double switch1Light0 = Switch1TimingNow();
#endif
		lightmap = engine->Level->Light.GetLevelLightmap(surface, zoneActor, model);
#if defined(FLIPENDO_SWITCH1)
		Switch1TimingLightmap(Switch1TimingNow() - switch1Light0);
#endif
	}
""",
    "Switch1TimingLightmap",
)

hook(
    engine / "SurrealEngine/Render/RenderSubsystem.cpp",
    '#include "RenderDevice/RenderDevice.h"\n',
    '#include "RenderDevice/RenderDevice.h"\n#if defined(FLIPENDO_SWITCH1)\n#include "switch1_frame_timing.h"\n#include "Packages/Engine/Resources/Level/ULevel.h"\n#endif\n',
    "switch1_frame_timing.h",
)
hook(
    engine / "SurrealEngine/Render/RenderSubsystem.cpp",
    """	Device->Unlock(true);
	if (SwitchStartupSaveDrawTrace())
		SwitchStartupLog("save draw unlock done");
""",
    """	Device->Unlock(true);
	if (SwitchStartupSaveDrawTrace())
		SwitchStartupLog("save draw unlock done");
#if defined(FLIPENDO_SWITCH1)
	const char* switch1Map = "-";
	if (engine->Level && engine->Level->package)
		switch1Map = engine->Level->package->GetPackageName().ToString().c_str();
	Switch1TimingFrameEnd(switch1Map);
#endif
""",
    "Switch1TimingFrameEnd",
)

hook(
    engine / "SurrealEngine/RenderDevice/Vulkan/VulkanRenderDevice.cpp",
    "#include <surrealwidgets/switch_startup_log.h>\n",
    "#include <surrealwidgets/switch_startup_log.h>\n#if defined(FLIPENDO_SWITCH1)\n#include \"switch1_frame_timing.h\"\n#endif\n",
    "switch1_frame_timing.h",
)
hook(
    engine / "SurrealEngine/RenderDevice/Vulkan/VulkanRenderDevice.cpp",
    "\t\tSwitchStartupOk(\"render targets\");\n",
    """		SwitchStartupOk("render targets");
#if defined(FLIPENDO_SWITCH1)
		Switch1TimingNoteTargets(Viewport->GetNativePixelWidth(), Viewport->GetNativePixelHeight(), (int)Textures->Scene->SceneSamples, UseVSync ? 1 : 0);
#endif
""",
    "Switch1TimingNoteTargets",
)

hook(
    engine / "SurrealEngine/RenderDevice/Vulkan/CommandBufferManager.cpp",
    "#include <surrealwidgets/switch_startup_log.h>\n",
    "#include <surrealwidgets/switch_startup_log.h>\n#if defined(FLIPENDO_SWITCH1)\n#include \"switch1_frame_timing.h\"\n#endif\n",
    "switch1_frame_timing.h",
)
hook(
    engine / "SurrealEngine/RenderDevice/Vulkan/CommandBufferManager.cpp",
    "\t\tPresentImageIndex = SwapChain->AcquireImage(ImageAvailableSemaphore.get());\n",
    """#if defined(FLIPENDO_SWITCH1)
		const double switch1Acquire0 = Switch1TimingNow();
#endif
		PresentImageIndex = SwapChain->AcquireImage(ImageAvailableSemaphore.get());
#if defined(FLIPENDO_SWITCH1)
		Switch1TimingAcquire(Switch1TimingNow() - switch1Acquire0);
#endif
""",
    "Switch1TimingAcquire",
)
hook(
    engine / "SurrealEngine/RenderDevice/Vulkan/CommandBufferManager.cpp",
    "\tVkResult result = vkWaitForFences(renderer->Device.get()->device, 1, &RenderFinishedFence->fence, VK_TRUE, 2'000'000'000ull);\n",
    """#if defined(FLIPENDO_SWITCH1)
	const double switch1Fence0 = Switch1TimingNow();
#endif
	VkResult result = vkWaitForFences(renderer->Device.get()->device, 1, &RenderFinishedFence->fence, VK_TRUE, 2'000'000'000ull);
#if defined(FLIPENDO_SWITCH1)
	Switch1TimingFence(Switch1TimingNow() - switch1Fence0);
#endif
""",
    "Switch1TimingFence",
)
# The logged fence wait is the transfer wait. The present fence at the end of
# SubmitCommands is a separate wait and was outside the split.
hook(
    engine / "SurrealEngine/RenderDevice/Vulkan/CommandBufferManager.cpp",
    "\t\tSwitchStartupLog(\"save draw fence wait\");\n\tVkResult result = vkWaitForFences(renderer->Device.get()->device, 1, &RenderFinishedFence->fence, VK_TRUE, 2'000'000'000ull);\n",
    """		SwitchStartupLog("save draw fence wait");
#if defined(FLIPENDO_SWITCH1)
	const double switch1Present0 = Switch1TimingNow();
#endif
	VkResult result = vkWaitForFences(renderer->Device.get()->device, 1, &RenderFinishedFence->fence, VK_TRUE, 2'000'000'000ull);
#if defined(FLIPENDO_SWITCH1)
	Switch1TimingPresent(Switch1TimingNow() - switch1Present0);
#endif
""",
    "Switch1TimingPresent",
)

# LEV2_FIRE1 fog zones rebuild every visible fogmap from every volumetric light.
# A light farther from the camera than its radius plus the surface reach cannot
# touch the ray to that surface. Skipping those lights keeps the same fog.
hook(
    engine / "SurrealEngine/Light/LightSystem.h",
    "	TextureInfo GetFogmap(UModel* model, int lightmapIndex, const Coords& coords, UZoneInfo* zoneActor);\n	void CheckLight(UActor* light);\n	void UpdateFogmapTexture(uint32_t* texels, UModel* model, const Coords& mapCoords, int lightMap, UZoneInfo* zoneActor);\n",
    "	TextureInfo GetFogmap(UModel* model, int lightmapIndex, const Coords& coords, UZoneInfo* zoneActor, const vec3& surfaceCenter, float surfaceRadius);\n	void CheckLight(UActor* light);\n	void UpdateFogmapTexture(uint32_t* texels, UModel* model, const Coords& mapCoords, int lightMap, UZoneInfo* zoneActor, const vec3& surfaceCenter, float surfaceRadius);\n",
    "surfaceCenter, float surfaceRadius",
)
hook(
    engine / "SurrealEngine/Light/LightSystem_Fog.cpp",
    '#include "Math/hsb.h"\n',
    '#include "Math/hsb.h"\n#include <algorithm>\n',
    "#include <algorithm>",
)
hook(
    engine / "SurrealEngine/Light/LightSystem_Fog.cpp",
    "	return GetFogmap(model, poly.BrushPolyIndex, worldCoords, zoneActor);\n",
    "	return GetFogmap(model, poly.BrushPolyIndex, worldCoords, zoneActor, mover->Location(), mover->CollisionRadius() + mover->CollisionHeight());\n",
    "mover->CollisionRadius()",
)
hook(
    engine / "SurrealEngine/Light/LightSystem_Fog.cpp",
    "	return GetFogmap(model, surface.LightMap, mapCoords, zoneActor);\n",
    "	return GetFogmap(model, surface.LightMap, mapCoords, zoneActor, surface.Center, surface.Radius);\n",
    "surface.Center, surface.Radius",
)
hook(
    engine / "SurrealEngine/Light/LightSystem_Fog.cpp",
    "TextureInfo LightSystem::GetFogmap(UModel* model, int lightmapIndex, const Coords& coords, UZoneInfo* zoneActor)\n",
    "TextureInfo LightSystem::GetFogmap(UModel* model, int lightmapIndex, const Coords& coords, UZoneInfo* zoneActor, const vec3& surfaceCenter, float surfaceRadius)\n",
    "GetFogmap(UModel* model, int lightmapIndex, const Coords& coords, UZoneInfo* zoneActor, const vec3& surfaceCenter",
)
hook(
    engine / "SurrealEngine/Light/LightSystem_Fog.cpp",
    "		UpdateFogmapTexture((uint32_t*)fogtexture->Mip.Data.data(), model, coords, lightmapIndex, zoneActor);\n",
    "		UpdateFogmapTexture((uint32_t*)fogtexture->Mip.Data.data(), model, coords, lightmapIndex, zoneActor, surfaceCenter, surfaceRadius);\n",
    "lightmapIndex, zoneActor, surfaceCenter, surfaceRadius",
)
hook(
    engine / "SurrealEngine/Light/LightSystem_Fog.cpp",
    """void LightSystem::UpdateFogmapTexture(uint32_t* dest, UModel* model, const Coords& mapCoords, int lightMap, UZoneInfo* zoneActor)
{
	FogmapBuilder builder;
	builder.Setup(model, mapCoords, lightMap, zoneActor);

	for (UActor* light : FogBalls)
	{
		builder.AddLight(light, engine->CameraLocation);
	}
""",
    """static bool FogLightCanReachSurface(UActor* light, const vec3& camera, const vec3& surfaceCenter, float surfaceRadius)
{
	// Fog is integrated along the ray from the camera to the surface. A light
	// whose sphere misses every such ray cannot change this fogmap.
	const float lightRadius = light->WorldVolumetricRadius();
	const vec3 lightPos = light->Location();
	const float surfaceReach = length(surfaceCenter - camera) + std::max(surfaceRadius, 0.0f);
	return length(lightPos - camera) <= lightRadius + surfaceReach;
}

void LightSystem::UpdateFogmapTexture(uint32_t* dest, UModel* model, const Coords& mapCoords, int lightMap, UZoneInfo* zoneActor, const vec3& surfaceCenter, float surfaceRadius)
{
	FogmapBuilder builder;
	builder.Setup(model, mapCoords, lightMap, zoneActor);

	for (UActor* light : FogBalls)
	{
		if (!FogLightCanReachSurface(light, engine->CameraLocation, surfaceCenter, surfaceRadius))
			continue;
		builder.AddLight(light, engine->CameraLocation);
	}
""",
    "FogLightCanReachSurface",
)

# The software clipper rasterizes at a fixed 2048x1080, larger than the
# 1280x720 Switch frame. Matching the frame cuts hut walk and sky draw.
# The hut camera still shows the hut, the trees, Hagrid, and Norbert.
hook(
    engine / "SurrealEngine/Render/BspClipper.h",
    """	const int ViewportWidth = 2048;
	const int ViewportHeight = 1080;
""",
    """	const int ViewportWidth = 1280;
	const int ViewportHeight = 720;
""",
    "ViewportWidth = 1280",
)

# Once per second the split log writes three unbuffered startup.log lines on
# the render thread. Each fflush to the SD card stalls one frame by about
# 24 ms. Boot lines stay flushed. After the first loop, play lines go to a
# writer thread so the once-a-second split still reaches the card.
p = engine / "SurrealWidgets/include/surrealwidgets/switch_startup_log.h"
text = p.read_text()
if "void SwitchStartupDeferFlush();" not in text:
    text = text.replace(
        "void SwitchStartupLog(const char* fmt, ...);\n",
        "void SwitchStartupLog(const char* fmt, ...);\nvoid SwitchStartupDeferFlush();\n",
        1,
    )
if "inline void SwitchStartupDeferFlush()" not in text:
    text = text.replace(
        "inline void SwitchStartupLog(const char*, ...) {}\n",
        "inline void SwitchStartupLog(const char*, ...) {}\ninline void SwitchStartupDeferFlush() {}\n",
        1,
    )
p.write_text(text)

p = engine / "SurrealWidgets/src/window/switch/switch_startup_log.cpp"
text = p.read_text()
if "g_deferFlush" not in text:
    old = '''static FILE* g_log = nullptr;
static int g_logFd = -1;
static std::mutex g_mutex;
'''
    new = '''static FILE* g_log = nullptr;
static int g_logFd = -1;
static std::mutex g_mutex;
static std::mutex g_fileMutex;
static std::atomic<bool> g_deferFlush{false};
static std::atomic<bool> g_writerRun{false};
static std::thread g_writer;
static char g_ring[64][176];
static unsigned g_ringHead = 0;
static unsigned g_ringTail = 0;

static void DrainRingLocked()
{
	if (!g_log)
	{
		g_ringTail = g_ringHead;
		return;
	}
	while (g_ringTail != g_ringHead)
	{
		fputs(g_ring[g_ringTail % 64], g_log);
		fputc('\\n', g_log);
		g_ringTail++;
	}
	fflush(g_log);
}

static void LogWriterMain()
{
	while (g_writerRun.load())
	{
		char batch[8][176];
		int n = 0;
		{
			std::lock_guard<std::mutex> lock(g_mutex);
			while (n < 8 && g_ringTail != g_ringHead)
			{
				memcpy(batch[n], g_ring[g_ringTail % 64], 176);
				g_ringTail++;
				n++;
			}
		}
		if (n == 0)
		{
			std::this_thread::sleep_for(std::chrono::milliseconds(5));
			continue;
		}
		// Ring mutex stays free so a frame can enqueue while the SD flush runs.
		std::lock_guard<std::mutex> fileLock(g_fileMutex);
		if (!g_log)
			continue;
		for (int i = 0; i < n; i++)
		{
			fputs(batch[i], g_log);
			fputc('\\n', g_log);
		}
		fflush(g_log);
	}
}
'''
    if old not in text:
        raise SystemExit(f"{p}: missing startup log globals")
    text = text.replace(old, new, 1)

    old = '''		(void)!write(g_logFd, line, len);
		fsync(g_logFd);
'''
    new = '''		if (g_log)
			fflush(g_log);
		(void)!write(g_logFd, line, len);
		fsync(g_logFd);
'''
    if old not in text:
        raise SystemExit(f"{p}: missing crash fsync")
    text = text.replace(old, new, 1)

    old = '''	(void)!write(g_logFd, line, len);
	fsync(g_logFd);
'''
    new = '''	if (g_log)
		fflush(g_log);
	(void)!write(g_logFd, line, len);
	fsync(g_logFd);
'''
    if old not in text:
        raise SystemExit(f"{p}: missing WriteCrashLine fsync")
    text = text.replace(old, new, 1)

    old = '''		if (g_log)
		{
			fputs(line, g_log);
			fputc('\\n', g_log);
			fflush(g_log);
		}
'''
    new = '''		if (g_log && g_deferFlush.load())
		{
			if (g_ringHead - g_ringTail < 64)
			{
				strncpy(g_ring[g_ringHead % 64], line, 175);
				g_ring[g_ringHead % 64][175] = 0;
				g_ringHead++;
			}
		}
		else if (g_log)
		{
			std::lock_guard<std::mutex> fileLock(g_fileMutex);
			fputs(line, g_log);
			fputc('\\n', g_log);
			fflush(g_log);
		}
'''
    if old not in text:
        raise SystemExit(f"{p}: missing SwitchStartupLog write")
    text = text.replace(old, new, 1)

    old = '''void SwitchStartupFail(const char* stage, const char* detail)
{
	SwitchStartupLog("FAIL %s %s", stage ? stage : "", detail ? detail : "");
}
'''
    new = '''void SwitchStartupDeferFlush()
{
	try
	{
		{
			std::lock_guard<std::mutex> lock(g_mutex);
			std::lock_guard<std::mutex> fileLock(g_fileMutex);
			if (g_log)
				fflush(g_log);
			g_deferFlush.store(true);
		}
		if (g_writerRun.exchange(true))
			return;
		try
		{
			// Stay joinable. libnx pthread_detach ignores the thread and always returns 88.
			g_writer = std::thread(LogWriterMain);
			SwitchStartupLog("OK defer-flush writer");
		}
		catch (const std::system_error& e)
		{
			g_writerRun.store(false);
			g_deferFlush.store(false);
			SwitchStartupLog("FAIL defer-flush thread code=%d", e.code().value());
		}
	}
	catch (const std::system_error& e)
	{
		g_deferFlush.store(false);
		SwitchStartupLog("FAIL defer-flush lock code=%d", e.code().value());
	}
}

void SwitchStartupFail(const char* stage, const char* detail)
{
	SwitchStartupLog("FAIL %s %s", stage ? stage : "", detail ? detail : "");
	std::lock_guard<std::mutex> lock(g_mutex);
	std::lock_guard<std::mutex> fileLock(g_fileMutex);
	DrainRingLocked();
	if (g_logFd >= 0)
		fsync(g_logFd);
}
'''
    if old not in text:
        raise SystemExit(f"{p}: missing SwitchStartupFail")
    text = text.replace(old, new, 1)
    p.write_text(text)
    print(f"overlay {p.relative_to(root)} play log")
else:
    old_defer = '''void SwitchStartupDeferFlush()
{
	{
		std::lock_guard<std::mutex> lock(g_mutex);
		std::lock_guard<std::mutex> fileLock(g_fileMutex);
		if (g_log)
			fflush(g_log);
		g_deferFlush.store(true);
	}
	if (g_writerRun.exchange(true))
		return;
	g_writer = std::thread(LogWriterMain);
	g_writer.detach();
}'''
    new_defer = '''void SwitchStartupDeferFlush()
{
	try
	{
		{
			std::lock_guard<std::mutex> lock(g_mutex);
			std::lock_guard<std::mutex> fileLock(g_fileMutex);
			if (g_log)
				fflush(g_log);
			g_deferFlush.store(true);
		}
		if (g_writerRun.exchange(true))
			return;
		try
		{
			// Stay joinable. libnx pthread_detach ignores the thread and always returns 88.
			g_writer = std::thread(LogWriterMain);
			SwitchStartupLog("OK defer-flush writer");
		}
		catch (const std::system_error& e)
		{
			g_writerRun.store(false);
			g_deferFlush.store(false);
			SwitchStartupLog("FAIL defer-flush thread code=%d", e.code().value());
		}
	}
	catch (const std::system_error& e)
	{
		g_deferFlush.store(false);
		SwitchStartupLog("FAIL defer-flush lock code=%d", e.code().value());
	}
}'''
    text = p.read_text()
    if "OK defer-flush writer" in text and "g_writer.detach();" not in text:
        print(f"overlay already {p.relative_to(root)} play log")
    elif old_defer in text:
        p.write_text(text.replace(old_defer, new_defer, 1))
        print(f"overlay {p.relative_to(root)} defer flush catch")
    elif "g_writer.detach();" in text:
        text = text.replace("\t\t\tg_writer = std::thread(LogWriterMain);\n\t\t\tg_writer.detach();\n",
                            "\t\t\t// Stay joinable. libnx pthread_detach ignores the thread and always returns 88.\n\t\t\tg_writer = std::thread(LogWriterMain);\n\t\t\tSwitchStartupLog(\"OK defer-flush writer\");\n",
                            1)
        if "g_writer.detach();" in text:
            raise SystemExit(f"{p}: log writer still detaches")
        p.write_text(text)
        print(f"overlay {p.relative_to(root)} joinable log writer")
    elif "g_writer = std::thread(LogWriterMain);" in text and "g_writer.detach();" not in text:
        text = text.replace(
            "\t\t\tg_writer = std::thread(LogWriterMain);\n",
            "\t\t\tg_writer = std::thread(LogWriterMain);\n\t\t\tSwitchStartupLog(\"OK defer-flush writer\");\n",
            1,
        )
        p.write_text(text)
        print(f"overlay {p.relative_to(root)} joinable log writer")
    else:
        raise SystemExit(f"{p}: missing SwitchStartupDeferFlush")

p = engine / "SurrealWidgets/src/window/switch/switch_startup_log.cpp"
text = p.read_text()
if "g_writer.detach();" in text:
    raise SystemExit(f"{p}: log writer still detaches")
if "OK defer-flush writer" not in text:
    raise SystemExit(f"{p}: log writer start is not confirmed")

# Join the play-log writer on shutdown. A joinable std::thread must not reach its destructor.
p = engine / "SurrealWidgets/src/window/switch/switch_startup_log.cpp"
text = p.read_text()
if "StopLogWriter" not in text:
    old_stop = '''void SwitchStartupWatchdogStop()
{
	if (!g_watchdogRun.exchange(false))
		return;
	if (g_watchdog.joinable())
		g_watchdog.join();
	SwitchStartupLog("OK watchdog-stop");
}'''
    new_stop = '''static void StopLogWriter()
{
	g_writerRun.store(false);
	if (g_writer.joinable())
		g_writer.join();
	std::lock_guard<std::mutex> lock(g_mutex);
	std::lock_guard<std::mutex> fileLock(g_fileMutex);
	DrainRingLocked();
	g_deferFlush.store(false);
	if (g_log)
		fflush(g_log);
}

void SwitchStartupWatchdogStop()
{
	StopLogWriter();
	if (!g_watchdogRun.exchange(false))
		return;
	if (g_watchdog.joinable())
		g_watchdog.join();
	SwitchStartupLog("OK watchdog-stop");
}'''
    if old_stop not in text:
        raise SystemExit(f"{p}: missing SwitchStartupWatchdogStop")
    p.write_text(text.replace(old_stop, new_stop, 1))
    print(f"overlay {p.relative_to(root)} join log writer")
else:
    print(f"overlay already {p.relative_to(root)} join log writer")

# HP1 dialogue: keep every MPEG frame. The scan length stops early on the zero padding
# after the last frame, and the decoder drops that last frame unless the padding is cut.
p = engine / "SurrealEngine/Packages/Engine/Resources/USound.cpp"
text = p.read_text()
old = '''	#define ALIGN(x, a) ((x & ~(a-1)) + a)
	samples.resize(ALIGN(source->GetSamples(), 4));
	// Keep exactly the samples read: ALIGN always adds 1-4 zeros, which a looping sound played as a gap at every wrap
	samples.resize(source->ReadSamples(samples.data(), samples.size()));

	frequency = source->GetFrequency();
	duration = samples.size() / (float)frequency;
	channels = source->GetChannels();
'''
new = '''	// minimp3's scanned length can stop before the clip ends. Keep reading until the decoder stops.
	const size_t chunk = 4096;
	for (;;)
	{
		size_t filled = samples.size();
		samples.resize(filled + chunk);
		size_t got = source->ReadSamples(samples.data() + filled, chunk);
		samples.resize(filled + got);
		if (got < chunk)
			break;
	}

	frequency = source->GetFrequency();
	channels = source->GetChannels();
	int channelCount = channels > 0 ? channels : 1;
	duration = (samples.size() / (float)channelCount) / (float)frequency;
'''
if "Keep reading until the decoder stops." in text:
    print(f"overlay already {p.relative_to(root)} dialogue length")
elif old not in text:
    raise SystemExit("USound.cpp missing dialogue sample load")
else:
    p.write_text(text.replace(old, new, 1))
    print(f"overlay {p.relative_to(root)} dialogue length")

p = engine / "SurrealEngine/Audio/AudioSource.cpp"
text = p.read_text()
if "MpegAudioBytes" in text:
    print(f"overlay already {p.relative_to(root)} dialogue mpeg trim")
else:
    needle = "class Mp3AudioSource : public AudioSource\n{\npublic:\n\tMp3AudioSource(Array<uint8_t> filedata) : input(std::move(filedata))\n\t{\n\t\tint error = mp3dec_ex_open_buf(&decoder, input.data(), input.size(), MP3D_SEEK_TO_SAMPLE);"
    insert = r'''// HP1 stores each MPEG clip with zero padding after the last frame. minimp3's frame
// scan wants ten following sync headers, so that padding makes decoder.samples stop
// short, and decode_frame drops the final frame because the next bytes are not a header.
static size_t MpegFrameBytes(const uint8_t* h)
{
	static const uint8_t halfrate[2][3][15] = {
		{ { 0,4,8,12,16,20,24,28,32,40,48,56,64,72,80 }, { 0,4,8,12,16,20,24,28,32,40,48,56,64,72,80 }, { 0,16,24,28,32,40,48,56,64,72,80,88,96,112,128 } },
		{ { 0,16,20,24,28,32,40,48,56,64,80,96,112,128,160 }, { 0,16,24,28,32,40,48,56,64,80,96,112,128,160,192 }, { 0,16,32,48,64,80,96,112,128,144,160,176,192,208,224 } },
	};
	static const unsigned rates[3] = { 44100, 48000, 32000 };
	int layer = (h[1] >> 1) & 3;
	int bitrateIndex = h[2] >> 4;
	int rateIndex = (h[2] >> 2) & 3;
	if (layer == 0 || bitrateIndex == 0 || bitrateIndex == 15 || rateIndex == 3)
		return 0;
	int mpeg1 = (h[1] & 0x8) ? 1 : 0;
	unsigned hz = rates[rateIndex] >> (mpeg1 ? 0 : 1) >> ((h[1] & 0x10) ? 0 : 1);
	unsigned kbps = 2u * halfrate[mpeg1][layer - 1][bitrateIndex];
	if (!hz || !kbps)
		return 0;
	int samples = (layer == 3) ? 384 : (1152 >> (((h[1] & 14) == 2) ? 1 : 0));
	int frame = samples * (int)kbps * 125 / (int)hz;
	if (layer == 3)
		frame &= ~3;
	if (h[2] & 0x2)
		frame += (layer == 3) ? 4 : 1;
	return frame > 4 ? (size_t)frame : 0;
}

static size_t MpegAudioBytes(const uint8_t* data, size_t size)
{
	size_t offset = 0;
	size_t end = 0;
	while (offset + 4 <= size && data[offset] == 0xff && (data[offset + 1] & 0xe0) == 0xe0)
	{
		size_t frame = MpegFrameBytes(data + offset);
		if (frame == 0 || offset + frame > size)
			break;
		offset += frame;
		end = offset;
	}
	return end ? end : size;
}

class Mp3AudioSource : public AudioSource
{
public:
	Mp3AudioSource(Array<uint8_t> filedata) : input(std::move(filedata))
	{
		size_t audioBytes = MpegAudioBytes(input.data(), input.size());
		if (audioBytes < input.size())
			input.resize(audioBytes);

		int error = mp3dec_ex_open_buf(&decoder, input.data(), input.size(), MP3D_SEEK_TO_SAMPLE);'''
    if needle not in text:
        raise SystemExit("AudioSource.cpp missing Mp3AudioSource open")
    text = text.replace(needle, insert, 1)
    old_samples = '''	int GetSamples() override
	{
		return decoder.samples / decoder.info.channels;
	}'''
    new_samples = '''	int GetSamples() override
	{
		if (decoder.info.channels <= 0)
			return 0;
		return (int)(decoder.samples / decoder.info.channels);
	}'''
    if old_samples not in text:
        raise SystemExit("AudioSource.cpp missing Mp3 GetSamples")
    text = text.replace(old_samples, new_samples, 1)
    p.write_text(text)
    print(f"overlay {p.relative_to(root)} dialogue mpeg trim")

# Switch 1 writes no logs unless Settings.json sets "SwitchLog": true.
p = engine / "SurrealWidgets/include/surrealwidgets/switch_startup_log.h"
text = p.read_text()
if "SwitchStartupLoggingEnabled" not in text:
    text = text.replace(
        "void SwitchStartupOpen();\n",
        "bool SwitchStartupLoggingEnabled();\nvoid SwitchStartupOpen();\n",
        1,
    )
    text = text.replace(
        "inline void SwitchStartupOpen() {}\n",
        "inline bool SwitchStartupLoggingEnabled() { return false; }\ninline void SwitchStartupOpen() {}\n",
        1,
    )
    p.write_text(text)
    print(f"overlay {p.relative_to(root)} log setting decl")
else:
    print(f"overlay already {p.relative_to(root)} log setting decl")

p = engine / "SurrealWidgets/src/window/switch/switch_startup_log.cpp"
text = p.read_text()
if "SwitchStartupLoggingEnabled" not in text:
    old = '''void SwitchStartupOpen()
{
	std::lock_guard<std::mutex> lock(g_mutex);
	if (g_log)
		return;
'''
    new = '''bool SwitchStartupLoggingEnabled()
{
	static int cached = -1;
	if (cached >= 0)
		return cached == 1;
	cached = 0;
	FILE* file = fopen(FLIPENDO_SD_ROOT "/SurrealEngine/Settings.json", "rb");
	if (!file)
		return false;
	char buf[65536];
	size_t n = fread(buf, 1, sizeof(buf) - 1, file);
	fclose(file);
	buf[n] = 0;
	const char* key = strstr(buf, "\\"SwitchLog\\"");
	if (!key)
		return false;
	const char* p = key + 11;
	while (*p == ' ' || *p == '\\t' || *p == '\\r' || *p == '\\n')
		++p;
	if (*p != ':')
		return false;
	++p;
	while (*p == ' ' || *p == '\\t' || *p == '\\r' || *p == '\\n')
		++p;
	if (strncmp(p, "true", 4) != 0)
		return false;
	char end = p[4];
	if (end != 0 && end != ',' && end != '}' && end != ' ' && end != '\\t' && end != '\\r' && end != '\\n')
		return false;
	cached = 1;
	return true;
}

void SwitchStartupOpen()
{
	if (!SwitchStartupLoggingEnabled())
		return;
	std::lock_guard<std::mutex> lock(g_mutex);
	if (g_log)
		return;
'''
    if old not in text:
        raise SystemExit(f"{p}: missing SwitchStartupOpen")
    text = text.replace(old, new, 1)
    text = text.replace(
        '''void SwitchStartupLog(const char* fmt, ...)
{
	SwitchStartupOpen();
''',
        '''void SwitchStartupLog(const char* fmt, ...)
{
	if (!SwitchStartupLoggingEnabled())
		return;
	SwitchStartupOpen();
''',
        1,
    )
    text = text.replace(
        '''void SwitchStartupDeferFlush()
{
	try
''',
        '''void SwitchStartupDeferFlush()
{
	if (!SwitchStartupLoggingEnabled())
		return;
	try
''',
        1,
    )
    if "if (!SwitchStartupLoggingEnabled())" not in text or "SwitchStartupDeferFlush()" not in text:
        raise SystemExit(f"{p}: log gate incomplete")
    p.write_text(text)
    print(f"overlay {p.relative_to(root)} log setting gate")
else:
    print(f"overlay already {p.relative_to(root)} log setting gate")

p = engine / "SurrealEngine/Engine.cpp"
text = p.read_text()
old = '''	Logger::Get()->SaveLogAsPlaintext((Directory::localAppData() / "SurrealEngine/SE-Log-LastRun.txt").string());
'''
new = '''#if defined(FLIPENDO_SWITCH1)
	if (SwitchStartupLoggingEnabled())
#endif
	Logger::Get()->SaveLogAsPlaintext((Directory::localAppData() / "SurrealEngine/SE-Log-LastRun.txt").string());
'''
if "SwitchStartupLoggingEnabled()" not in text:
    if old not in text:
        raise SystemExit("Engine.cpp missing SE log save")
    if '#include <surrealwidgets/switch_startup_log.h>' not in text:
        raise SystemExit("Engine.cpp missing startup log include")
    p.write_text(text.replace(old, new, 1))
    print(f"overlay {p.relative_to(root)} se log gate")
else:
    print(f"overlay already {p.relative_to(root)} se log gate")

p = engine / "SurrealEngine/LauncherSettings.cpp"
text = p.read_text()
# Ledge-stall split. The once-a-second play log keeps only the last frame of
# each second, so the frame after a hang present can last about a second and
# never appear. These hooks record that frame when SwitchLog is true.
hook(
    engine / "SurrealEngine/Packages/Engine/Actors/UActor.cpp",
    '#include "VM/Frame.h"\n',
    '#include "VM/Frame.h"\n#if defined(FLIPENDO_SWITCH1)\n#include "switch1_frame_timing.h"\n#endif\n',
    "switch1_frame_timing.h",
)
hook(
    engine / "SurrealEngine/Packages/Engine/Actors/UActor.cpp",
    """	if (engine->LaunchInfo.IsKnowWonder()) // HP1's ProcessState: the latent action is polled after the Tick event
		PollLatentAction(elapsed);

	if (StateFrame)
	{
		LatentRunState latentState = StateFrame->GetLatentState();
		if (latentState == LatentRunState::Sleep)
		{
			// the time left lives in LatentFloat (saved with the actor); done once under half a tick
			LatentFloat() -= elapsed;
			if (LatentFloat() < elapsed * 0.5f)
				StateFrame->SetLatentState(LatentRunState::Continue);
		}
		else if (latentState == LatentRunState::FinishInterpolation)
		{
			if (!bInterpolating())
				StateFrame->SetLatentState(LatentRunState::Continue);
		}

		if (Role() >= ROLE_SimulatedProxy && StateFrame->GetLatentState() == LatentRunState::Continue)
		{
			StateFrame->Tick();
		}
	}
""",
    """#if defined(FLIPENDO_SWITCH1)
	const bool switch1Player = engine->viewport && engine->viewport->Actor() == this;
	const double switch1Mount0 = switch1Player ? Switch1TimingNow() : 0.0;
#endif
	if (engine->LaunchInfo.IsKnowWonder()) // HP1's ProcessState: the latent action is polled after the Tick event
		PollLatentAction(elapsed);

	if (StateFrame)
	{
		LatentRunState latentState = StateFrame->GetLatentState();
		if (latentState == LatentRunState::Sleep)
		{
			// the time left lives in LatentFloat (saved with the actor); done once under half a tick
			LatentFloat() -= elapsed;
			if (LatentFloat() < elapsed * 0.5f)
				StateFrame->SetLatentState(LatentRunState::Continue);
		}
		else if (latentState == LatentRunState::FinishInterpolation)
		{
			if (!bInterpolating())
				StateFrame->SetLatentState(LatentRunState::Continue);
		}

		if (Role() >= ROLE_SimulatedProxy && StateFrame->GetLatentState() == LatentRunState::Continue)
		{
			StateFrame->Tick();
		}
	}
#if defined(FLIPENDO_SWITCH1)
	if (switch1Player)
	{
		Switch1TimingMount(Switch1TimingNow() - switch1Mount0);
		Switch1TimingNotePlayer(GetStateName().ToString().c_str());
	}
#endif
""",
    "Switch1TimingMount",
)
hook(
    engine / "SurrealEngine/Packages/Engine/Actors/UActor_Phys.cpp",
    '#include "KW.h"\n',
    '#include "KW.h"\n#if defined(FLIPENDO_SWITCH1)\n#include "switch1_frame_timing.h"\n#endif\n',
    "switch1_frame_timing.h",
)
hook(
    engine / "SurrealEngine/Packages/Engine/Actors/UActor_Phys.cpp",
    """void UActor::TickPhysics(float elapsed)
{
	// KnowWonder's own physics (src/knowwonder/KWPhysics.cpp): one step with the whole frame time
	if (engine->LaunchInfo.IsKnowWonder() && KW::UseKWPhysics())
	{
		KW::PhysicsTick(this, elapsed);
		return;
	}
""",
    """void UActor::TickPhysics(float elapsed)
{
#if defined(FLIPENDO_SWITCH1)
	const double switch1Coll0 = Switch1TimingNow();
#endif
	// KnowWonder's own physics (src/knowwonder/KWPhysics.cpp): one step with the whole frame time
	if (engine->LaunchInfo.IsKnowWonder() && KW::UseKWPhysics())
	{
		KW::PhysicsTick(this, elapsed);
#if defined(FLIPENDO_SWITCH1)
		Switch1TimingCollision(Switch1TimingNow() - switch1Coll0);
#endif
		return;
	}
""",
    "Switch1TimingCollision",
)
hook(
    engine / "SurrealEngine/Packages/Engine/Actors/UActor_Animation.cpp",
    '#include "KW.h"\n',
    '#include "KW.h"\n#if defined(FLIPENDO_SWITCH1)\n#include "switch1_frame_timing.h"\n#endif\n',
    "switch1_frame_timing.h",
)
hook(
    engine / "SurrealEngine/Packages/Engine/Actors/UActor_Animation.cpp",
    """void UActor::TickAnimation(float elapsed)
{
	if (engine->LaunchInfo.IsKnowWonder()) // HP1 anim channels/tweening (src/knowwonder/Anim)
	{
		KW::TickAnimation(this, elapsed);
		return;
	}
""",
    """void UActor::TickAnimation(float elapsed)
{
#if defined(FLIPENDO_SWITCH1)
	const double switch1Anim0 = Switch1TimingNow();
#endif
	if (engine->LaunchInfo.IsKnowWonder()) // HP1 anim channels/tweening (src/knowwonder/Anim)
	{
		KW::TickAnimation(this, elapsed);
#if defined(FLIPENDO_SWITCH1)
		Switch1TimingAnimation(Switch1TimingNow() - switch1Anim0);
#endif
		return;
	}
""",
    "Switch1TimingAnimation",
)
hook(
    engine / "SurrealEngine/Engine.cpp",
    "\t\trender->DrawGame(levelElapsed);\n",
    """#if defined(FLIPENDO_SWITCH1)
		const double switch1Draw0 = Switch1TimingNow();
#endif
		render->DrawGame(levelElapsed);
#if defined(FLIPENDO_SWITCH1)
		Switch1TimingDraw(Switch1TimingNow() - switch1Draw0);
		Switch1TimingWriteStall();
#endif
""",
    "Switch1TimingDraw",
)
hook(
    engine / "SurrealEngine/Render/RenderSubsystem.cpp",
    """#if defined(FLIPENDO_SWITCH1)
	const char* switch1Map = "-";
	if (engine->Level && engine->Level->package)
		switch1Map = engine->Level->package->GetPackageName().ToString().c_str();
	Switch1TimingFrameEnd(switch1Map);
#endif
""",
    """#if defined(FLIPENDO_SWITCH1)
	const char* switch1Map = "-";
	if (engine->Level && engine->Level->package)
		switch1Map = engine->Level->package->GetPackageName().ToString().c_str();
	if (engine->viewport && engine->viewport->Actor())
		Switch1TimingNotePlayer(engine->viewport->Actor()->GetStateName().ToString().c_str());
	Switch1TimingFrameEnd(switch1Map);
#endif
""",
    "Switch1TimingNotePlayer",
)

if 'settings["SwitchLog"]' not in text:
    old = '''	settings["RenderDevice"] = std::move(rendev);
	settings["Games"] = std::move(games);
	settings["ShowFpsCounter"] = JsonValue::boolean(ShowFpsCounter);
'''
    new = '''	settings["RenderDevice"] = std::move(rendev);
	settings["Games"] = std::move(games);
	settings["ShowFpsCounter"] = JsonValue::boolean(ShowFpsCounter);
	if (SwitchStartupLoggingEnabled())
		settings["SwitchLog"] = JsonValue::boolean(true);
'''
    if old not in text:
        raise SystemExit("LauncherSettings.cpp missing settings save")
    p.write_text(text.replace(old, new, 1))
    print(f"overlay {p.relative_to(root)} preserve SwitchLog")
else:
    print(f"overlay already {p.relative_to(root)} preserve SwitchLog")
PY
