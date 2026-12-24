# Flipendo platform flags. Included from src/engine/CMakeLists.txt before subdirectories so SurrealWidgets
# sees the same options. Switch 2 (ounce-devkit, CMAKE_SYSTEM_NAME NintendoSwitch) is an explicit platform:
# no X11, XInput, fontconfig, gio, ALSA, or UNIX-socket extras.

option(FLIPENDO_SWITCH1 "Build original Nintendo Switch homebrew (libnx + NVK)" OFF)

if(NINTENDO_SWITCH OR NINTENDO_SWITCH2 OR CMAKE_SYSTEM_NAME STREQUAL "NintendoSwitch")
	set(FLIPENDO_SWITCH2 TRUE)
else()
	set(FLIPENDO_SWITCH2 FALSE)
endif()

if(FLIPENDO_SWITCH1)
	set(FLIPENDO_SWITCH2 TRUE)
endif()

if(FLIPENDO_SWITCH2)
	set(_flipendo_discord_default OFF)
	set(_flipendo_desktop_default OFF)
else()
	set(_flipendo_discord_default ON)
	set(_flipendo_desktop_default ON)
endif()

option(FLIPENDO_ENABLE_DISCORD "Discord Rich Presence over desktop IPC" ${_flipendo_discord_default})
option(FLIPENDO_DESKTOP_EXTRAS "Build SurrealEditor and SurrealDebugger" ${_flipendo_desktop_default})
option(FLIPENDO_SWITCH2_DIAG "Switch 2 diagnostic build: startup.log, no MSAA, no optional gfx/audio" OFF)

if(FLIPENDO_SWITCH2)
	if(FLIPENDO_SWITCH1)
		message(STATUS "Flipendo platform: Nintendo Switch (original)")
		add_compile_definitions(FLIPENDO_SWITCH1)
	else()
		message(STATUS "Flipendo platform: Nintendo Switch 2")
	endif()
	add_compile_definitions(FLIPENDO_SWITCH2)
	include_directories(${CMAKE_CURRENT_SOURCE_DIR}/..)
	# Official Switch 1 portlibs have no Vulkan headers. Use the engine's Khronos headers.
	include_directories(${CMAKE_CURRENT_SOURCE_DIR}/SurrealGPU/include)
	if(NOT FLIPENDO_ENABLE_DISCORD)
		add_compile_definitions(FLIPENDO_ENABLE_DISCORD=0)
	endif()
	if(FLIPENDO_SWITCH2_DIAG)
		message(STATUS "Flipendo Switch 2 diagnostic build")
		add_compile_definitions(FLIPENDO_SWITCH2_DIAG)
	endif()
endif()
