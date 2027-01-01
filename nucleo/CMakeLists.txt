cmake_minimum_required(VERSION 3.29) # por CMAKE_TEST_LAUNCHER: antes se ignora y memcheck pasaría sin valgrind
project(horyzon LANGUAGES C CXX)
set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
if(NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release)
endif()
option(HORYZON_PRUEBAS "Compilar pruebas y mediciones" ON)
set(HORYZON_SANITIZAR "" CACHE STRING "Sanitizers para compilar: address,undefined o thread")
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
set(CMAKE_CXX_SCAN_FOR_MODULES OFF) # no hay módulos, y sus opciones confunden a clang-tidy

include(FetchContent)
FetchContent_Declare(json URL https://github.com/nlohmann/json/releases/download/v3.12.0/json.tar.xz
  URL_HASH SHA256=42f6e95cad6ec532fd372391373363b62a14af6d771056dbfc86160e6dfff7aa)
FetchContent_MakeAvailable(json)

# Wayland: del sistema, o de una carpeta (-DHORYZON_SYSROOT) cuando no están las cabeceras instaladas.
if(HORYZON_SYSROOT)
  set(WL_INC ${HORYZON_SYSROOT}/usr/include)
  set(WL_ESCANER ${HORYZON_SYSROOT}/usr/bin/wayland-scanner)
  set(WL_PROTOS ${HORYZON_SYSROOT}/usr/share/wayland-protocols)
  find_library(WL_LIB NAMES libwayland-client.so.0 REQUIRED)
else()
  find_package(PkgConfig REQUIRED)
  pkg_check_modules(WL REQUIRED IMPORTED_TARGET wayland-client)
  pkg_get_variable(WL_PROTOS wayland-protocols pkgdatadir)
  find_program(WL_ESCANER wayland-scanner REQUIRED)
  set(WL_LIB PkgConfig::WL)
endif()
set(GEN ${CMAKE_CURRENT_BINARY_DIR}/generado)
file(MAKE_DIRECTORY ${GEN})
set(PROTOCOLOS)
foreach(p ext-data-control ext-foreign-toplevel-list ext-image-capture-source ext-image-copy-capture)
  list(APPEND PROTOCOLOS ${WL_PROTOS}/staging/${p}/${p}-v1.xml)
endforeach()
list(APPEND PROTOCOLOS ${CMAKE_CURRENT_SOURCE_DIR}/protocolos/wlr-gamma-control-unstable-v1.xml)
set(GENERADOS)
foreach(x ${PROTOCOLOS})
  get_filename_component(n ${x} NAME_WE)
  string(REGEX REPLACE "(-unstable)?-v1$" "" n ${n})
  add_custom_command(OUTPUT ${GEN}/${n}.h ${GEN}/${n}.c
    COMMAND ${WL_ESCANER} client-header ${x} ${GEN}/${n}.h
    COMMAND ${WL_ESCANER} private-code ${x} ${GEN}/${n}.c DEPENDS ${x})
  list(APPEND GENERADOS ${GEN}/${n}.h ${GEN}/${n}.c)
endforeach()

add_compile_options(-Wall -Wextra)
if(HORYZON_SANITIZAR)
  add_compile_options(-fsanitize=${HORYZON_SANITIZAR} -fno-omit-frame-pointer -fno-sanitize-recover=all)
  add_link_options(-fsanitize=${HORYZON_SANITIZAR})
endif()

add_library(nucleo STATIC src/busqueda.cpp src/calculo.cpp src/aplicaciones.cpp src/estado.cpp src/cajon.cpp
  src/copiado.cpp src/sistema.cpp src/compositor.cpp src/ajustes.cpp src/archivos.cpp src/herramientas.cpp src/luz.cpp
  src/sonido.cpp src/miniaturas.cpp src/acompanar.cpp src/grupos.cpp ${GENERADOS})
target_include_directories(nucleo PUBLIC src PRIVATE ${GEN})
target_include_directories(nucleo SYSTEM PRIVATE ${WL_INC})
target_link_libraries(nucleo PUBLIC nlohmann_json::nlohmann_json PRIVATE ${WL_LIB} ${CMAKE_DL_LIBS})
find_package(Threads REQUIRED)
target_link_libraries(nucleo PUBLIC Threads::Threads)
add_executable(horyzon src/main.cpp)
target_link_libraries(horyzon PRIVATE nucleo)

# El fondo de pantalla. De libglvnd usa solo las cabeceras de EGL y OpenGL ES: la biblioteca se busca al abrir.
FetchContent_Declare(glvnd URL https://github.com/NVIDIA/libglvnd/archive/refs/tags/v1.7.0.tar.gz
  URL_HASH SHA256=073e7292788d4d3eeb45ea6c7bdcce9bfdb3b3eef8d7dbd47f2f30dce046ef98)
FetchContent_MakeAvailable(glvnd)
set(FONDO ${CMAKE_CURRENT_SOURCE_DIR}/../fondo)
add_executable(horyzon-fondo ${FONDO}/horizonte.cpp)
target_include_directories(horyzon-fondo SYSTEM PRIVATE ${glvnd_SOURCE_DIR}/include)
target_compile_definitions(horyzon-fondo PRIVATE GL_GLES_PROTOTYPES=1 EGL_NO_X11)
target_link_libraries(horyzon-fondo PRIVATE ${CMAKE_DL_LIBS})

if(HORYZON_PRUEBAS)
  FetchContent_Declare(Catch2 GIT_REPOSITORY https://github.com/catchorg/Catch2 GIT_TAG v3.8.1 GIT_SHALLOW ON)
  FetchContent_Declare(rapidcheck GIT_REPOSITORY https://github.com/emil-e/rapidcheck GIT_TAG 2c3c4365aca21ef4e612768fdc95b1ce8b39a651)
  FetchContent_MakeAvailable(Catch2 rapidcheck)
  add_executable(pruebas pruebas/pruebas.cpp)
  target_include_directories(pruebas PRIVATE ${FONDO})
  target_link_libraries(pruebas PRIVATE nucleo Catch2::Catch2WithMain rapidcheck)
  add_executable(medir pruebas/medir.cpp)
  target_link_libraries(medir PRIVATE nucleo)
  set(XMLP ${CMAKE_CURRENT_SOURCE_DIR}/pruebas/protocolos/wlr-virtual-pointer-unstable-v1.xml)
  add_custom_command(OUTPUT ${GEN}/virtual-pointer.h ${GEN}/virtual-pointer.c
    COMMAND ${WL_ESCANER} client-header ${XMLP} ${GEN}/virtual-pointer.h
    COMMAND ${WL_ESCANER} private-code ${XMLP} ${GEN}/virtual-pointer.c DEPENDS ${XMLP})
  add_executable(simulador pruebas/simulador.cpp ${GEN}/virtual-pointer.h ${GEN}/virtual-pointer.c)
  target_include_directories(simulador PRIVATE ${GEN} ${WL_INC})
  target_link_libraries(simulador PRIVATE nucleo ${WL_LIB})
  enable_testing()
  add_test(NAME pruebas COMMAND pruebas)
  if(NOT HORYZON_SANITIZAR)
    if(NOT CMAKE_TEST_LAUNCHER) # adentro de valgrind no: sería revisar a Mesa
      # Dibuja con el procesador, chiquito: alcanza para saber que los sombreadores compilan. Sin Mesa se saltea.
      add_test(NAME fondo COMMAND horyzon-fondo ${CMAKE_CURRENT_BINARY_DIR}/fondo.ppm programa=1 ancho=96 alto=54 muestras=1 mapa=256 lugar=2 descanso=0 cuando=1782000000)
      set_tests_properties(fondo PROPERTIES SKIP_RETURN_CODE 77 TIMEOUT 120 ENVIRONMENT HORYZON_DIBUJO=${FONDO}/dibujo)
    endif()
    include(cmake/calidad.cmake)
  endif()
endif()
