# Build zipdir for the Linux host while the engine is cross-compiled.
# Included from src/engine/CMakeLists.txt. Sets FLIPENDO_HOST_ZIPDIR.

function(flipendo_add_host_zipdir)
	set(_flipendo_root "${CMAKE_CURRENT_SOURCE_DIR}/..")
	get_filename_component(_flipendo_root "${_flipendo_root}" ABSOLUTE)
	set(_host_src "${_flipendo_root}/cmake/host-zipdir")
	set(_host_dir "${CMAKE_BINARY_DIR}/host-tools")
	set(_host_zipdir "${_host_dir}/zipdir")

	if(NOT EXISTS "${_host_src}/CMakeLists.txt")
		message(FATAL_ERROR "host zipdir CMake project missing: ${_host_src}")
	endif()

	# Never inherit the Switch toolchain wrapper or aarch64 compilers.
	set(_host_cmake "/usr/bin/cmake")
	if(NOT EXISTS "${_host_cmake}")
		find_program(_host_cmake_found cmake)
		if(NOT _host_cmake_found)
			message(FATAL_ERROR "native cmake not found for host zipdir")
		endif()
		set(_host_cmake "${_host_cmake_found}")
	endif()

	set(_host_cc "/usr/bin/gcc")
	set(_host_cxx "/usr/bin/g++")
	if(DEFINED FLIPENDO_HOST_C_COMPILER AND NOT FLIPENDO_HOST_C_COMPILER STREQUAL "")
		set(_host_cc "${FLIPENDO_HOST_C_COMPILER}")
	endif()
	if(DEFINED FLIPENDO_HOST_CXX_COMPILER AND NOT FLIPENDO_HOST_CXX_COMPILER STREQUAL "")
		set(_host_cxx "${FLIPENDO_HOST_CXX_COMPILER}")
	endif()
	if(NOT EXISTS "${_host_cc}" OR NOT EXISTS "${_host_cxx}")
		message(FATAL_ERROR "host C/C++ compilers not found (${_host_cc}, ${_host_cxx})")
	endif()

	set(_zipdir_inputs
		"${_host_src}/CMakeLists.txt"
		"${CMAKE_CURRENT_SOURCE_DIR}/Tools/Zipdir/Zipdir.cpp"
		"${CMAKE_CURRENT_SOURCE_DIR}/Tools/Zipdir/ZipWriter.cpp"
		"${CMAKE_CURRENT_SOURCE_DIR}/Tools/Zipdir/ZipWriter.h"
		"${CMAKE_CURRENT_SOURCE_DIR}/Tools/Zipdir/DataBuffer.cpp"
		"${CMAKE_CURRENT_SOURCE_DIR}/Tools/Zipdir/DataBuffer.h"
		"${CMAKE_CURRENT_SOURCE_DIR}/Tools/Zipdir/IODevice.h"
		"${CMAKE_CURRENT_SOURCE_DIR}/Tools/Zipdir/MemoryDevice.cpp"
		"${CMAKE_CURRENT_SOURCE_DIR}/Tools/Zipdir/MemoryDevice.h"
		"${CMAKE_CURRENT_SOURCE_DIR}/Tools/Zipdir/FilePath.cpp"
		"${CMAKE_CURRENT_SOURCE_DIR}/Tools/Zipdir/FilePath.h"
		"${CMAKE_CURRENT_SOURCE_DIR}/Tools/Zipdir/File.cpp"
		"${CMAKE_CURRENT_SOURCE_DIR}/Tools/Zipdir/File.h"
		"${CMAKE_CURRENT_SOURCE_DIR}/Tools/Zipdir/Directory.cpp"
		"${CMAKE_CURRENT_SOURCE_DIR}/Tools/Zipdir/Directory.h"
		"${CMAKE_CURRENT_SOURCE_DIR}/Tools/Zipdir/UTF16.cpp"
		"${CMAKE_CURRENT_SOURCE_DIR}/Tools/Zipdir/UTF16.h"
		"${CMAKE_CURRENT_SOURCE_DIR}/Thirdparty/miniz/miniz.c"
		"${CMAKE_CURRENT_SOURCE_DIR}/Thirdparty/miniz/miniz.h"
	)

	add_custom_command(
		OUTPUT "${_host_zipdir}"
		COMMAND "${_host_cmake}" -E make_directory "${_host_dir}"
		COMMAND /usr/bin/env
			-u CMAKE_TOOLCHAIN_FILE -u CMAKE_PREFIX_PATH
			-u CFLAGS -u CXXFLAGS -u CPPFLAGS -u LDFLAGS
			-u C_FLAGS -u CXX_FLAGS -u CC -u CXX
			"${_host_cmake}"
				-S "${_host_src}"
				-B "${_host_dir}"
				-G Ninja
				-DCMAKE_BUILD_TYPE=Release
				-DCMAKE_TOOLCHAIN_FILE=
				-DCMAKE_C_COMPILER=${_host_cc}
				-DCMAKE_CXX_COMPILER=${_host_cxx}
				-DCMAKE_C_FLAGS=
				-DCMAKE_CXX_FLAGS=
				-DENGINE_DIR=${CMAKE_CURRENT_SOURCE_DIR}
		COMMAND /usr/bin/env
			-u CMAKE_TOOLCHAIN_FILE
			-u CFLAGS -u CXXFLAGS -u CPPFLAGS -u LDFLAGS
			-u CC -u CXX
			"${_host_cmake}" --build "${_host_dir}" --target zipdir
		DEPENDS ${_zipdir_inputs}
		COMMENT "Building host zipdir with ${_host_cxx}"
		VERBATIM
	)
	add_custom_target(zipdir_host DEPENDS "${_host_zipdir}")

	set(FLIPENDO_HOST_ZIPDIR "${_host_zipdir}" PARENT_SCOPE)
	set(FLIPENDO_HOST_ZIPDIR "${_host_zipdir}" CACHE FILEPATH "Host zipdir used to pack SurrealEngine.pk3" FORCE)
endfunction()
