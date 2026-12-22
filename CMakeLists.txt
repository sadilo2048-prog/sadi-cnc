cmake_minimum_required(VERSION 3.21)

project(SadiCNC VERSION 0.2.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

include(CTest)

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
    set_property(TARGET sadi-cnc PROPERTY
        QT_ANDROID_PACKAGE_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/android"
    )
endif()

if(BUILD_TESTING AND NOT ANDROID)
    find_package(Qt6 6.8 REQUIRED COMPONENTS Test)

    qt_add_executable(test_project_store
        tests/test_project_store.cpp
        ProjectStore.h
        ProjectStore.cpp
    )

    target_link_libraries(test_project_store
        PRIVATE
            Qt6::Core
            Qt6::Test
    )

    add_test(NAME project_store COMMAND test_project_store)
endif()
