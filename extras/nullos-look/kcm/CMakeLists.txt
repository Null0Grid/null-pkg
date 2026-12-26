# nullos page in System Settings > Appearance & Style (checklist step 45): mode and bar.
# Built and installed by ../install.sh.
cmake_minimum_required(VERSION 3.20)
project(kcm_nullos LANGUAGES CXX)
find_package(ECM 6.0 REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)
find_package(Qt6 6.6 REQUIRED COMPONENTS Core Qml Quick)
find_package(KF6 6.0 REQUIRED COMPONENTS CoreAddons KCMUtils)
kcmutils_add_qml_kcm(kcm_nullos SOURCES kcm_nullos.cpp)
target_link_libraries(kcm_nullos PRIVATE Qt::Core Qt::Qml Qt::Quick KF6::CoreAddons KF6::KCMUtils)
