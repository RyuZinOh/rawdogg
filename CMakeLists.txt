cmake_minimum_required(VERSION 3.28...4.0)

project(rawdogg VERSION 0.0.4 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 26)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
set(CMAKE_COLOR_DIAGNOSTICS ON)

if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE Debug CACHE STRING "" FORCE)
endif()

find_package(Qt6 6.12 REQUIRED COMPONENTS Core Gui Qml Quick Sql ShaderTools)
find_package(PkgConfig REQUIRED)
pkg_check_modules(XKBCOMMON REQUIRED IMPORTED_TARGET xkbcommon)

qt_standard_project_setup(REQUIRES 6.12)

qt_add_executable(rawdogg)

file(GLOB_RECURSE QML_ABS CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/application/*.qml")
file(GLOB_RECURSE CPP_SOURCES CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/src/*.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/*.hpp"
)

set(QML_FILES "")
foreach(_abs_path IN LISTS QML_ABS)
    file(RELATIVE_PATH _rel_path "${CMAKE_CURRENT_SOURCE_DIR}" "${_abs_path}")
    list(APPEND QML_FILES "${_rel_path}")
endforeach()

qt_add_qml_module(rawdogg
    URI rawdogg
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/qml/rawdogg"
    NO_PLUGIN
    QML_FILES ${QML_FILES}
    SOURCES ${CPP_SOURCES}
    RESOURCES
        data/np.toml
        data/words_np.toml
)
qt_add_shaders(rawdogg "menu_shaders"
    PREFIX "/qt/qml/rawdogg"
    FILES shaders/menu.frag
)

target_include_directories(rawdogg PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/src"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/app"
)

target_compile_definitions(rawdogg PRIVATE
    RAWDOGG_VERSION="${PROJECT_VERSION}"
    QT_NO_CAST_FROM_ASCII
    QT_NO_CAST_TO_ASCII
    QT_NO_FOREACH
    QT_NO_KEYWORDS
    QT_STRICT_ITERATORS
    QT_DISABLE_DEPRECATED_BEFORE=0x060C00
)

target_compile_options(rawdogg PRIVATE
    -Wall
    -Wextra
    -Wpedantic
    -Wshadow
    -Wconversion
    -fno-exceptions
    -fno-rtti
)

target_link_libraries(rawdogg PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::Sql
    PkgConfig::XKBCOMMON
)

include(GNUInstallDirs)
install(TARGETS rawdogg RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES rawdogg.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
