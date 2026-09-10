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

# On Apple platforms the app embeds a framework, not a bare dylib.
if(CMAKE_SYSTEM_NAME STREQUAL "iOS")
  set_target_properties(qjsprobe PROPERTIES
    FRAMEWORK TRUE
    FRAMEWORK_VERSION A
    MACOSX_FRAMEWORK_IDENTIFIER io.github.panchofb.qjsprobe
    MACOSX_FRAMEWORK_BUNDLE_VERSION 1
    MACOSX_FRAMEWORK_SHORT_VERSION_STRING 1.0
    XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED NO
    XCODE_ATTRIBUTE_DEFINES_MODULE YES
    BUILD_RPATH "@executable_path/Frameworks"
    INSTALL_NAME_DIR "@rpath")
endif()
