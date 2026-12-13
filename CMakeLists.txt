cmake_minimum_required(VERSION 3.21)
project(HackerNews LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 20)
include(FetchContent)
FetchContent_Declare(pocketbook-sdk-qt6
  GIT_REPOSITORY https://github.com/fstanis/pocketbook-sdk-qt6.git
  GIT_TAG main)
FetchContent_MakeAvailable(pocketbook-sdk-qt6)
pocketbook_add_app(HackerNews SOURCES src/main.cpp src/wifi.cpp)
