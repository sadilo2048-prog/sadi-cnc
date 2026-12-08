cmake_minimum_required(VERSION 3.21)

project(SadiCNC VERSION 0.3.0 LANGUAGES CXX)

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
    StepImporter.h
    StepImporter.cpp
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
    set(OCCT_ROOT "${CMAKE_CURRENT_SOURCE_DIR}/third_party/occt")
    set(OCCT_INCLUDE_DIR "${OCCT_ROOT}/include/opencascade")
    set(OCCT_LIB_DIR "${OCCT_ROOT}/lib")

    if(NOT EXISTS "${OCCT_LIB_DIR}/libTKDESTEP.so")
        message(FATAL_ERROR "OCCT Android libraries are missing. Download the OCCT workflow artifact before configuring the APK.")
    endif()

    set(OCCT_ANDROID_LIB_NAMES
        TKDESTEP TKDE TKXCAF TKXSBase TKVCAF TKCAF TKLCAF TKCDF
        TKBO TKPrim TKV3d TKService TKMesh TKShHealing TKHLR
        TKTopAlgo TKGeomAlgo TKBRep TKGeomBase TKG3d TKG2d TKMath TKernel
    )

    set(OCCT_ANDROID_LIBRARIES)
    foreach(OCCT_LIB_NAME IN LISTS OCCT_ANDROID_LIB_NAMES)
        set(OCCT_LIB_PATH "${OCCT_LIB_DIR}/lib${OCCT_LIB_NAME}.so")
        if(NOT EXISTS "${OCCT_LIB_PATH}")
            message(FATAL_ERROR "Required OCCT dependency is missing: ${OCCT_LIB_PATH}")
        endif()
        list(APPEND OCCT_ANDROID_LIBRARIES "${OCCT_LIB_PATH}")
    endforeach()

    if(NOT EXISTS "${OCCT_LIB_DIR}/libc++_shared.so")
        message(FATAL_ERROR "Android C++ shared runtime was not staged with OCCT.")
    endif()

    target_include_directories(sadi-cnc PRIVATE "${OCCT_INCLUDE_DIR}")
    target_link_libraries(sadi-cnc PRIVATE ${OCCT_ANDROID_LIBRARIES})

    set_property(TARGET sadi-cnc APPEND PROPERTY
        QT_ANDROID_EXTRA_LIBS ${OCCT_ANDROID_LIBRARIES} "${OCCT_LIB_DIR}/libc++_shared.so"
    )

    qt_add_resources(sadi-cnc "occt_resources"
        PREFIX "/occt"
        BASE "${OCCT_ROOT}/share/opencascade/resources"
        FILES
            StdResource/Standard
            StdResource/StandardLite
            StdResource/Plugin
            StdResource/XCAF
            StdResource/TObj
            StdResource/MigrationSheet.txt
            XSTEPResource/STEP
            XSTEPResource/IGES
            XSMessage/XSTEP.us
            XSMessage/XSTEP.fr
            UnitsAPI/Units.dat
            BOPAlgo/BOPAlgo.msg
    )

    set_property(TARGET sadi-cnc PROPERTY
        QT_ANDROID_PACKAGE_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/android"
    )
endif()