cmake_minimum_required(VERSION 3.21)

project(burgherr)

set(CMAKE_MODULE_PATH ${CMAKE_MODULE_PATH} "${CEF_ROOT}/cmake")
find_package(CEF REQUIRED)
add_subdirectory(${CEF_LIBCEF_DLL_WRAPPER_PATH} libcef_dll_wrapper)

SET_CEF_TARGET_OUT_DIR()

list(APPEND CEF_COMPILER_DEFINES
  BURGHERR_NAME="${APP_NAME}"
  BURGHERR_URL="${APP_URL}"
  )

set(SHARED_SOURCES
  src/burgherr_app.cc
  src/burgherr_app.h
  src/burgherr_handler.cc
  src/burgherr_handler.h
  src/gpu_preference.h
  )

if(OS_WINDOWS)
  ADD_LOGICAL_TARGET(libcef_lib "${CEF_LIB_DEBUG}" "${CEF_LIB_RELEASE}")

  set(WINDOW_ICON_RC "${CMAKE_CURRENT_BINARY_DIR}/window_icon.rc")
  file(WRITE ${WINDOW_ICON_RC}
    "#include \"${CMAKE_CURRENT_SOURCE_DIR}/src/win/resource.h\"\n"
    "IDR_WINDOW_ICON RCDATA \"${CMAKE_CURRENT_SOURCE_DIR}/assets/icon.png\"\n"
    )

  add_library(burgherr SHARED
    ${SHARED_SOURCES}
    src/win/gpu_preference.cc
    src/win/main.cc
    src/win/resource.h
    src/win/window_icon.cc
    src/win/window_icon.h
    ${WINDOW_ICON_RC}
    )
  SET_LIBRARY_TARGET_PROPERTIES(burgherr)
  target_include_directories(burgherr PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
  add_dependencies(burgherr libcef_dll_wrapper)
  target_link_libraries(burgherr libcef_lib libcef_dll_wrapper ${CEF_STANDARD_LIBS} advapi32.lib ole32.lib shell32.lib)
  set_target_properties(burgherr PROPERTIES OUTPUT_NAME ${APP_NAME})

  COPY_SINGLE_FILE(burgherr "${CEF_BINARY_DIR}/bootstrap.exe" "${CEF_TARGET_OUT_DIR}/${APP_NAME}.exe")
  COPY_FILES(burgherr "${CEF_BINARY_FILES}" "${CEF_BINARY_DIR}" "${CEF_TARGET_OUT_DIR}")
  COPY_FILES(burgherr "${CEF_RESOURCE_FILES}" "${CEF_RESOURCE_DIR}" "${CEF_TARGET_OUT_DIR}")
  SET_LPAC_ACLS(burgherr)
  return()
endif()

list(APPEND CEF_COMPILER_FLAGS -fobjc-arc)
list(APPEND CEF_COMPILER_DEFINES GL_SILENCE_DEPRECATION)

set(APP_BUNDLE "${CEF_TARGET_OUT_DIR}/${APP_NAME}.app")

add_executable(burgherr MACOSX_BUNDLE ${SHARED_SOURCES} src/mac/gpu_preference.cc src/mac/main.mm)
SET_EXECUTABLE_TARGET_PROPERTIES(burgherr)
target_include_directories(burgherr PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
add_dependencies(burgherr libcef_dll_wrapper)
target_link_libraries(burgherr libcef_dll_wrapper ${CEF_STANDARD_LIBS} "-framework IOKit")
set_target_properties(burgherr PROPERTIES
  OUTPUT_NAME ${APP_NAME}
  MACOSX_BUNDLE_INFO_PLIST ${CMAKE_CURRENT_SOURCE_DIR}/Info.plist
  )
# CEF's COPY_MAC_FRAMEWORK runs `ln -sf A Current`. On a rebuild that creates
# Versions/A/A, which fails codesign verification.
set(FRAMEWORK_DIR "${APP_BUNDLE}/Contents/Frameworks/Chromium Embedded Framework.framework")
add_custom_command(
  TARGET burgherr
  POST_BUILD
  COMMAND ${CMAKE_COMMAND} -E copy_directory
          "${CEF_BINARY_DIR}/Chromium Embedded Framework.framework"
          "${FRAMEWORK_DIR}/Versions/A"
  COMMAND ln -sfn A "${FRAMEWORK_DIR}/Versions/Current"
  COMMAND ln -sfn "Versions/Current/Chromium Embedded Framework" "${FRAMEWORK_DIR}/Chromium Embedded Framework"
  COMMAND ln -sfn Versions/Current/Libraries "${FRAMEWORK_DIR}/Libraries"
  COMMAND ln -sfn Versions/Current/Resources "${FRAMEWORK_DIR}/Resources"
  VERBATIM
  )

foreach(_suffixes ${CEF_HELPER_APP_SUFFIXES})
  string(REPLACE ":" ";" _suffixes ${_suffixes})
  list(GET _suffixes 0 _name_suffix)
  list(GET _suffixes 1 _target_suffix)
  list(GET _suffixes 2 BUNDLE_ID_SUFFIX)

  set(_helper_target "burgherr_helper${_target_suffix}")
  set(HELPER_NAME "${APP_NAME} Helper${_name_suffix}")
  set(_helper_info_plist "${CMAKE_CURRENT_BINARY_DIR}/helper-Info${_target_suffix}.plist")
  configure_file(helper-Info.plist ${_helper_info_plist} @ONLY)

  add_executable(${_helper_target} MACOSX_BUNDLE src/mac/helper.cc)
  SET_EXECUTABLE_TARGET_PROPERTIES(${_helper_target})
  add_dependencies(${_helper_target} libcef_dll_wrapper)
  target_link_libraries(${_helper_target} libcef_dll_wrapper ${CEF_STANDARD_LIBS})
  set_target_properties(${_helper_target} PROPERTIES
    MACOSX_BUNDLE_INFO_PLIST ${_helper_info_plist}
    OUTPUT_NAME ${HELPER_NAME}
    )

  add_dependencies(burgherr ${_helper_target})
  add_custom_command(
    TARGET burgherr
    POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_directory
            "${CEF_TARGET_OUT_DIR}/${HELPER_NAME}.app"
            "${APP_BUNDLE}/Contents/Frameworks/${HELPER_NAME}.app"
    VERBATIM
    )
endforeach()
