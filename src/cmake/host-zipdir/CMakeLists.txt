# Native Linux build of SurrealEngine's zipdir packaging tool.
# Used when the engine itself is cross-compiled (Switch 2 / AArch64): zipdir
# must run on the build host. This project must be configured with a host
# compiler and without the Switch toolchain file.
cmake_minimum_required(VERSION 3.15)
project(flipendo_host_zipdir LANGUAGES C CXX)

if(NOT ENGINE_DIR)
	message(FATAL_ERROR "ENGINE_DIR must point at the SurrealEngine source tree")
endif()
if(NOT EXISTS "${ENGINE_DIR}/Tools/Zipdir/Zipdir.cpp")
	message(FATAL_ERROR "ENGINE_DIR does not contain Tools/Zipdir/Zipdir.cpp: ${ENGINE_DIR}")
endif()
if(NOT CMAKE_SYSTEM_NAME STREQUAL "Linux")
	message(FATAL_ERROR "host zipdir must be a Linux native build, got CMAKE_SYSTEM_NAME=${CMAKE_SYSTEM_NAME}")
endif()
if(CMAKE_SYSTEM_PROCESSOR MATCHES "aarch64|ARM|arm")
	message(FATAL_ERROR "host zipdir must not be built for ${CMAKE_SYSTEM_PROCESSOR}")
endif()

set(ZIPDIR_SOURCES
	${ENGINE_DIR}/Tools/Zipdir/Zipdir.cpp
	${ENGINE_DIR}/Tools/Zipdir/ZipWriter.cpp
	${ENGINE_DIR}/Tools/Zipdir/DataBuffer.cpp
	${ENGINE_DIR}/Tools/Zipdir/MemoryDevice.cpp
	${ENGINE_DIR}/Tools/Zipdir/FilePath.cpp
	${ENGINE_DIR}/Tools/Zipdir/File.cpp
	${ENGINE_DIR}/Tools/Zipdir/Directory.cpp
	${ENGINE_DIR}/Tools/Zipdir/UTF16.cpp
	${ENGINE_DIR}/Thirdparty/miniz/miniz.c
)

add_executable(zipdir ${ZIPDIR_SOURCES})
target_include_directories(zipdir PRIVATE
	${ENGINE_DIR}/Tools/Zipdir
	${ENGINE_DIR}/Thirdparty/miniz
	${ENGINE_DIR}/Thirdparty
)
set_target_properties(zipdir PROPERTIES
	CXX_STANDARD 20
	CXX_STANDARD_REQUIRED ON
	C_STANDARD 17
	C_STANDARD_REQUIRED ON
	RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}
)
if(UNIX AND NOT APPLE)
	target_compile_definitions(zipdir PRIVATE UNIX _UNIX)
endif()
if(APPLE)
	target_link_libraries(zipdir "-framework CoreFoundation")
elseif(HAIKU)
	target_link_libraries(zipdir "-lbe")
endif()
