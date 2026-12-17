cmake_minimum_required(VERSION 3.21)
project(EdgeSelectionModelTests LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
enable_testing()

find_package(Qt6 6.8 REQUIRED COMPONENTS Core Test)

add_executable(tst_edge_selection_model
    tst_edge_selection_model.cpp
    ../../EdgeSelectionModel.h
    ../../EdgeSelectionModel.cpp
)

target_include_directories(tst_edge_selection_model PRIVATE ../..)
target_link_libraries(tst_edge_selection_model PRIVATE Qt6::Core Qt6::Test)

add_test(NAME edge_selection_model COMMAND tst_edge_selection_model)
