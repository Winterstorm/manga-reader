cmake_minimum_required(VERSION 3.20)
project(qjsprobe C)
set(CMAKE_C_STANDARD 11)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

set(QJS_ENABLE_INSTALL OFF CACHE BOOL "" FORCE)
set(QJS_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
add_subdirectory(vendor EXCLUDE_FROM_ALL)

add_library(qjsprobe SHARED shim.c)
target_link_libraries(qjsprobe PRIVATE qjs)
target_include_directories(qjsprobe PRIVATE vendor)
