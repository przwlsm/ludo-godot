cmake_minimum_required(VERSION 3.22.1)
project(feel CXX)
find_package(oboe REQUIRED CONFIG)
add_library(feel SHARED feel.cpp)
target_link_libraries(feel oboe::oboe log)
# Android 15+ devices may use 16 KB memory pages.
target_link_options(feel PRIVATE "-Wl,-z,max-page-size=16384")
