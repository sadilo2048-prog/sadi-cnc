cmake_minimum_required(VERSION 3.21)

project(SadiCNC VERSION 0.2.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 6.8 REQUIRED COMPONENTS Gui Quick)

qt_standard_project_setup(REQUIRES 6.8)

qt_add_executable(sadi-cnc
    main.cpp
    ProjectStore.h
    ProjectStore.cpp
    MeshView.h
    MeshView.cpp
)

qt_add_qml_module(sadi-cnc
    URI SadiCNC
    VERSION 1.0
    QML_FILES
        Main.qml
)

target_link_libraries(sadi-cnc
    PRIVATE
        Qt6::Gui
        Qt6::Quick
)

set_target_properties(sadi-cnc PROPERTIES
    OUTPUT_NAME "SadiCNC"
)

if(ANDROID)
    # NDK r27 defaults to 4 KB ELF alignment; make this target 16 KB-ready.
    target_link_options(sadi-cnc PRIVATE
        "-Wl,-z,max-page-size=16384"
        "-Wl,-z,common-page-size=16384"
    )

    set_property(TARGET sadi-cnc PROPERTY
        QT_ANDROID_PACKAGE_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/android"
    )
endif()
