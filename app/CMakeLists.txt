cmake_minimum_required(VERSION 3.21)
project(warpchy-helm LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
if(NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release)
endif()

find_package(Qt6 REQUIRED COMPONENTS Core Gui Network Qml Quick QuickControls2 DBus Test)

# The live preview runs the wallpaper engine's own shader and WarpField component. Copy them
# from ../engine whenever it is present, so the preview can never drift from the wallpaper.
foreach(shared warp.frag.qsb WarpField.qml)
  if(EXISTS ${CMAKE_SOURCE_DIR}/../engine/${shared})
    configure_file(${CMAKE_SOURCE_DIR}/../engine/${shared} ${CMAKE_SOURCE_DIR}/src/${shared} COPYONLY)
  endif()
endforeach()

# Everything but main.cpp, shared by the app and the tests, so each source
# compiles once and a new file in src/ needs no line here.
file(GLOB warpchy-helm_sources CONFIGURE_DEPENDS src/*.cpp src/*.h)
list(REMOVE_ITEM warpchy-helm_sources ${CMAKE_SOURCE_DIR}/src/main.cpp)
add_library(warpchy-helm_core STATIC ${warpchy-helm_sources})
target_include_directories(warpchy-helm_core PUBLIC src)
target_link_libraries(warpchy-helm_core PUBLIC
  Qt6::Core Qt6::Gui Qt6::Network Qt6::Qml Qt6::Quick Qt6::QuickControls2 Qt6::DBus)
target_compile_options(warpchy-helm_core PUBLIC -Wall -Wextra)

add_executable(warpchy-helm src/main.cpp src/resources.qrc)
target_link_libraries(warpchy-helm PRIVATE warpchy-helm_core)

# The tests load the real Main.qml, so they carry the resources too.
enable_testing()
add_executable(warpchy-helm_tests tests/warpchy-helm_tests.cpp src/resources.qrc)
target_link_libraries(warpchy-helm_tests PRIVATE warpchy-helm_core Qt6::Test)
add_test(NAME warpchy-helm_tests COMMAND warpchy-helm_tests)
set_tests_properties(warpchy-helm_tests PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)

# `cmake --install build --prefix ~/.local` puts the app in the launcher
# before it is packaged; a package installs the same files under /usr.
include(GNUInstallDirs)
install(TARGETS warpchy-helm RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES share/warpchy-helm.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
install(FILES share/warpchy-helm.svg DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/hicolor/scalable/apps)
install(FILES ${CMAKE_SOURCE_DIR}/../LICENSE DESTINATION ${CMAKE_INSTALL_DATADIR}/licenses/warpchy-helm)
