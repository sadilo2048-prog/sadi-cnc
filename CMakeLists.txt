cmake_minimum_required(VERSION 3.21)

project(SadiCNC VERSION 0.3.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 6.10 REQUIRED COMPONENTS Gui Quick)

qt_standard_project_setup(REQUIRES 6.10)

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

    # QT_ANDROID_EXTRA_LIBS are loaded in listed order: dependencies first.
    set(OCCT_ANDROID_LIB_NAMES
        TKernel TKMath TKG2d TKG3d TKGeomBase TKBRep TKDE TKCDF TKLCAF
        TKGeomAlgo TKTopAlgo TKPrim TKShHealing TKBO TKCAF TKService
        TKMesh TKHLR TKV3d TKVCAF TKXCAF TKXSBase TKDESTEP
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

    # Keep the application binary compatible with Android 16 KB page-size devices.
    target_link_options(sadi-cnc PRIVATE
        "-Wl,-z,max-page-size=16384"
        "-Wl,-z,common-page-size=16384"
    )

    # Link in reverse dependency order so each OCCT library can resolve
    # symbols from the libraries it depends on.
    set(OCCT_LINK_LIBRARIES ${OCCT_ANDROID_LIBRARIES})
    list(REVERSE OCCT_LINK_LIBRARIES)
    target_link_libraries(sadi-cnc PRIVATE ${OCCT_LINK_LIBRARIES})

    # Keep Android packaging order dependency-first for native library loading.
    set_property(TARGET sadi-cnc APPEND PROPERTY
        QT_ANDROID_EXTRA_LIBS "${OCCT_LIB_DIR}/libc++_shared.so" ${OCCT_ANDROID_LIBRARIES}
    )

    set(OCCT_RESOURCE_DIR "${OCCT_ROOT}/share/opencascade/resources")
    qt_add_resources(sadi-cnc "occt_resources"
        PREFIX "/occt"
        BASE "${OCCT_RESOURCE_DIR}"
        FILES
            "${OCCT_RESOURCE_DIR}/StdResource/Standard"
            "${OCCT_RESOURCE_DIR}/StdResource/StandardLite"
            "${OCCT_RESOURCE_DIR}/StdResource/Plugin"
            "${OCCT_RESOURCE_DIR}/StdResource/XCAF"
            "${OCCT_RESOURCE_DIR}/StdResource/TObj"
            "${OCCT_RESOURCE_DIR}/TObj/TObj.msg"
            "${OCCT_RESOURCE_DIR}/SHMessage/SHAPE.us"
            "${OCCT_RESOURCE_DIR}/SHMessage/SHAPE.fr"
            "${OCCT_RESOURCE_DIR}/StdResource/MigrationSheet.txt"
            "${OCCT_RESOURCE_DIR}/XSTEPResource/STEP"
            "${OCCT_RESOURCE_DIR}/XSTEPResource/IGES"
            "${OCCT_RESOURCE_DIR}/XSMessage/XSTEP.us"
            "${OCCT_RESOURCE_DIR}/XSMessage/XSTEP.fr"
            "${OCCT_RESOURCE_DIR}/UnitsAPI/Units.dat"
            "${OCCT_RESOURCE_DIR}/BOPAlgo/BOPAlgo.msg"
    )

    set_property(TARGET sadi-cnc PROPERTY
        QT_ANDROID_PACKAGE_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/android"
    )
endif()