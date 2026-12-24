cmake_minimum_required(VERSION 3.13)

# The SDK is part of the build container; on the host set PICO_SDK_PATH.
include($ENV{PICO_SDK_PATH}/external/pico_sdk_import.cmake)

project(@PROJECT_NAME@ C CXX ASM)
pico_sdk_init()

file(GLOB sources ${CMAKE_CURRENT_LIST_DIR}/src/*.c ${CMAKE_CURRENT_LIST_DIR}/src/*.cpp)
add_executable(firmware ${sources})
target_include_directories(firmware PRIVATE include)
target_link_libraries(firmware pico_stdlib)
pico_add_extra_outputs(firmware) # firmware.uf2, firmware.bin
