cmake_minimum_required(VERSION 3.28)
project(tero LANGUAGES C CXX)
set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
if(NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release)
endif()
option(TERO_PRUEBAS "Compilar pruebas y mediciones" ON)
option(TERO_SANITIZAR "Usar ASan y UBSan" OFF)

include(FetchContent)
FetchContent_Declare(json URL https://github.com/nlohmann/json/releases/download/v3.12.0/json.tar.xz
  URL_HASH SHA256=42f6e95cad6ec532fd372391373363b62a14af6d771056dbfc86160e6dfff7aa)
FetchContent_MakeAvailable(json)

# Wayland: del sistema, o de una carpeta (-DTERO_SYSROOT) cuando no están las cabeceras instaladas.
if(TERO_SYSROOT)
  set(WL_INC ${TERO_SYSROOT}/usr/include)
  set(WL_ESCANER ${TERO_SYSROOT}/usr/bin/wayland-scanner)
  set(WL_PROTOS ${TERO_SYSROOT}/usr/share/wayland-protocols)
  find_library(WL_LIB NAMES libwayland-client.so.0 REQUIRED)
else()
  find_package(PkgConfig REQUIRED)
  pkg_check_modules(WL REQUIRED IMPORTED_TARGET wayland-client)
  pkg_get_variable(WL_PROTOS wayland-protocols pkgdatadir)
  find_program(WL_ESCANER wayland-scanner REQUIRED)
  set(WL_LIB PkgConfig::WL)
endif()
set(XML ${WL_PROTOS}/staging/ext-data-control/ext-data-control-v1.xml)
set(GEN ${CMAKE_CURRENT_BINARY_DIR}/generado)
file(MAKE_DIRECTORY ${GEN})
add_custom_command(OUTPUT ${GEN}/ext-data-control.h ${GEN}/ext-data-control.c
  COMMAND ${WL_ESCANER} client-header ${XML} ${GEN}/ext-data-control.h
  COMMAND ${WL_ESCANER} private-code ${XML} ${GEN}/ext-data-control.c DEPENDS ${XML})

set(XMLL ${CMAKE_CURRENT_SOURCE_DIR}/protocolos/wlr-gamma-control-unstable-v1.xml)
add_custom_command(OUTPUT ${GEN}/wlr-gamma-control.h ${GEN}/wlr-gamma-control.c
  COMMAND ${WL_ESCANER} client-header ${XMLL} ${GEN}/wlr-gamma-control.h
  COMMAND ${WL_ESCANER} private-code ${XMLL} ${GEN}/wlr-gamma-control.c DEPENDS ${XMLL})

add_compile_options(-Wall -Wextra)
if(TERO_SANITIZAR)
  add_compile_options(-fsanitize=address,undefined -fno-omit-frame-pointer)
  add_link_options(-fsanitize=address,undefined)
endif()

add_library(nucleo STATIC src/busqueda.cpp src/calculo.cpp src/aplicaciones.cpp src/estado.cpp src/cajon.cpp
  src/copiado.cpp src/sistema.cpp src/compositor.cpp src/ajustes.cpp src/archivos.cpp src/herramientas.cpp src/luz.cpp
  ${GEN}/ext-data-control.c ${GEN}/ext-data-control.h ${GEN}/wlr-gamma-control.c ${GEN}/wlr-gamma-control.h)
target_include_directories(nucleo PUBLIC src PRIVATE ${GEN} ${WL_INC})
target_link_libraries(nucleo PUBLIC nlohmann_json::nlohmann_json PRIVATE ${WL_LIB} ${CMAKE_DL_LIBS})
find_package(Threads REQUIRED)
target_link_libraries(nucleo PUBLIC Threads::Threads)
add_executable(tero src/main.cpp)
target_link_libraries(tero PRIVATE nucleo)

if(TERO_PRUEBAS)
  FetchContent_Declare(Catch2 GIT_REPOSITORY https://github.com/catchorg/Catch2 GIT_TAG v3.8.1 GIT_SHALLOW ON)
  FetchContent_Declare(rapidcheck GIT_REPOSITORY https://github.com/emil-e/rapidcheck GIT_TAG master GIT_SHALLOW ON)
  FetchContent_MakeAvailable(Catch2 rapidcheck)
  add_executable(pruebas pruebas/pruebas.cpp)
  target_link_libraries(pruebas PRIVATE nucleo Catch2::Catch2WithMain rapidcheck)
  add_executable(medir pruebas/medir.cpp)
  target_link_libraries(medir PRIVATE nucleo)
endif()
if(TERO_PRUEBAS)
  set(XMLP ${CMAKE_CURRENT_SOURCE_DIR}/pruebas/protocolos/wlr-virtual-pointer-unstable-v1.xml)
  add_custom_command(OUTPUT ${GEN}/virtual-pointer.h ${GEN}/virtual-pointer.c
    COMMAND ${WL_ESCANER} client-header ${XMLP} ${GEN}/virtual-pointer.h
    COMMAND ${WL_ESCANER} private-code ${XMLP} ${GEN}/virtual-pointer.c DEPENDS ${XMLP})
  add_executable(simulador pruebas/simulador.cpp ${GEN}/virtual-pointer.h ${GEN}/virtual-pointer.c)
  target_include_directories(simulador PRIVATE ${GEN} ${WL_INC})
  target_link_libraries(simulador PRIVATE nucleo ${WL_LIB})
endif()
