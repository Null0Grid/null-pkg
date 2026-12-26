# nullos Settings (checklist step 45): our own settings app. Appearance (the mode) and the
# taskbar (wall, style, hiding); "More settings" opens KDE's System Settings for the rest.
# Built and installed by ../install.sh.
cmake_minimum_required(VERSION 3.20)
project(null-settings LANGUAGES CXX)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_CXX_STANDARD 17)
find_package(Qt6 6.6 REQUIRED COMPONENTS Core Gui Widgets Qml Quick DBus)
add_executable(null-settings main.cpp qml.qrc)
target_link_libraries(null-settings PRIVATE Qt6::Core Qt6::Gui Qt6::Widgets Qt6::Qml Qt6::Quick Qt6::DBus)
install(TARGETS null-settings DESTINATION bin)
install(FILES nullos-settings.desktop DESTINATION share/applications)
