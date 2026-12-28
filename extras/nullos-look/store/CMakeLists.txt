# Null Store (checklist step 48b): apps from null and Flathub in one place. The page layout
# follows nullos Settings, with the Neon Lab title, featured banner and app tiles (design C).
# Built and installed by ../install.sh.
cmake_minimum_required(VERSION 3.20)
project(null-store LANGUAGES CXX)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_CXX_STANDARD 17)
find_package(Qt6 6.6 REQUIRED COMPONENTS Core Gui Widgets Qml Quick)
add_executable(null-store main.cpp qml.qrc)
target_link_libraries(null-store PRIVATE Qt6::Core Qt6::Gui Qt6::Widgets Qt6::Qml Qt6::Quick)
install(TARGETS null-store DESTINATION bin)
install(PROGRAMS null-store-backend DESTINATION libexec)
install(FILES nullos-store.desktop DESTINATION share/applications)
install(FILES store-featured.json DESTINATION share/nullos)
install(FILES icons/nullos-store.svg DESTINATION share/icons/hicolor/scalable/apps)
