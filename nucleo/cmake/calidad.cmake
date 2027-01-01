# SPDX-License-Identifier: GPL-3.0-only
# Control de calidad:  cmake --build <carpeta> --target asan | tsan | memcheck | tidy | cppcheck | complejidad | difuso | calidad
# Todos fallan si encuentran algo.
set(HORYZON_TAREAS 4 CACHE STRING "Trabajos a la vez en los controles")

# Un sanitizer cambia todo lo que se compila, y ASan, TSan y valgrind no pueden ir juntos: cada uno tiene su carpeta.
function(horyzon_sanitizer nombre cuales)
  set(dir ${CMAKE_BINARY_DIR}/${nombre})
  add_custom_target(${nombre}
    COMMAND ${CMAKE_COMMAND} -S ${CMAKE_SOURCE_DIR} -B ${dir} -G ${CMAKE_GENERATOR} -DCMAKE_BUILD_TYPE=RelWithDebInfo
      -DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER} -DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}
      -DHORYZON_SANITIZAR=${cuales} -DHORYZON_SYSROOT=${HORYZON_SYSROOT} ${ARGN}
      -DFETCHCONTENT_SOURCE_DIR_JSON=${json_SOURCE_DIR} -DFETCHCONTENT_SOURCE_DIR_GLVND=${glvnd_SOURCE_DIR} -DFETCHCONTENT_SOURCE_DIR_CATCH2=${Catch2_SOURCE_DIR}
      -DFETCHCONTENT_SOURCE_DIR_RAPIDCHECK=${rapidcheck_SOURCE_DIR}
    COMMAND ${CMAKE_COMMAND} --build ${dir} --target horyzon pruebas repaso-motor repaso-archivos repaso-cuentas repaso-hyprland -j ${HORYZON_TAREAS}
    COMMAND ${CMAKE_CTEST_COMMAND} --test-dir ${dir} --output-on-failure -j ${HORYZON_TAREAS}
    USES_TERMINAL VERBATIM)
endfunction()
horyzon_sanitizer(asan address,undefined)
horyzon_sanitizer(tsan thread)
# Sin sanitizer y corriendo las pruebas adentro de valgrind: ve la memoria sin inicializar, que ASan no.
string(JOIN "$<SEMICOLON>" HORYZON_MEMCHECK valgrind --quiet --error-exitcode=1 --track-origins=yes --leak-check=full --errors-for-leak-kinds=definite)
horyzon_sanitizer(memcheck "" "-DCMAKE_TEST_LAUNCHER=${HORYZON_MEMCHECK}")

# Fuzzing con libFuzzer, que solo viene con clang (paquetes clang y libclang-rt-dev). No va en "calidad": busca al azar y tarda lo que le den.
find_program(HORYZON_CLANGXX NAMES clang++ clang++-21)
find_program(HORYZON_CLANG NAMES clang clang-21)
set(HORYZON_DIFUSO_SEGUNDOS 60 CACHE STRING "Cuánto busca cada programa de fuzzing")
set(HORYZON_CLANG_OPCIONES "" CACHE STRING "Opciones extra para clang, por ejemplo -resource-dir=...")
add_custom_target(difuso
  COMMAND ${CMAKE_COMMAND} -S ${CMAKE_SOURCE_DIR} -B ${CMAKE_BINARY_DIR}/difuso -G ${CMAKE_GENERATOR} -DCMAKE_BUILD_TYPE=RelWithDebInfo
    -DCMAKE_CXX_COMPILER=${HORYZON_CLANGXX} -DCMAKE_C_COMPILER=${HORYZON_CLANG} -DCMAKE_CXX_FLAGS=${HORYZON_CLANG_OPCIONES} -DCMAKE_C_FLAGS=${HORYZON_CLANG_OPCIONES}
    -DHORYZON_SANITIZAR=address,undefined -DHORYZON_DIFUSO=${HORYZON_DIFUSO_SEGUNDOS} -DHORYZON_SYSROOT=${HORYZON_SYSROOT}
    -DFETCHCONTENT_SOURCE_DIR_JSON=${json_SOURCE_DIR} -DFETCHCONTENT_SOURCE_DIR_GLVND=${glvnd_SOURCE_DIR}
  COMMAND ${CMAKE_COMMAND} --build ${CMAKE_BINARY_DIR}/difuso --target difuso-motor difuso-archivos difuso-cuentas difuso-hyprland -j ${HORYZON_TAREAS}
  COMMAND ${CMAKE_CTEST_COMMAND} --test-dir ${CMAKE_BINARY_DIR}/difuso --output-on-failure -j 4
  USES_TERMINAL VERBATIM)

# Las pruebas no: cppcheck no entiende las funciones que llenan una lista por referencia, y Catch2 hace lentísimo a clang-tidy.
file(GLOB_RECURSE HORYZON_FUENTES CONFIGURE_DEPENDS ${CMAKE_SOURCE_DIR}/src/*.cpp ${CMAKE_SOURCE_DIR}/../fondo/*.cpp)
function(horyzon_analizador nombre programa)
  find_program(HORYZON_${nombre} ${programa})
  if(HORYZON_${nombre})
    add_custom_target(${nombre} COMMAND ${HORYZON_${nombre}} ${ARGN} WORKING_DIRECTORY ${CMAKE_SOURCE_DIR} USES_TERMINAL VERBATIM)
  else()
    add_custom_target(${nombre} COMMAND ${CMAKE_COMMAND} -E echo "Falta instalar ${programa}" COMMAND ${CMAKE_COMMAND} -E false VERBATIM)
  endif()
  add_dependencies(${nombre} nucleo) # para que existan las cabeceras de los protocolos
endfunction()
horyzon_analizador(tidy run-clang-tidy -quiet -p ${CMAKE_BINARY_DIR} -j ${HORYZON_TAREAS} ${HORYZON_FUENTES})
horyzon_analizador(cppcheck cppcheck --quiet --std=c++23 --language=c++ --enable=warning,performance,portability --inline-suppr
  --suppress=missingInclude --suppress=missingIncludeSystem
  --suppress=iterateByValue # recorrer un json como texto siempre crea una copia
  --error-exitcode=1 -j ${HORYZON_TAREAS} -I src ${HORYZON_FUENTES})

# Ninguna función con más de 15 caminos, salvo las de complejas.txt. Lizard es de Python: lo baja uv, o pipx donde no hay uv.
find_program(HORYZON_UVX uvx)
find_program(HORYZON_PIPX pipx)
set(HORYZON_LIZARD lizard==1.26.3)
if(HORYZON_UVX)
  set(HORYZON_LIZARD ${HORYZON_UVX} ${HORYZON_LIZARD})
elseif(HORYZON_PIPX)
  set(HORYZON_LIZARD ${HORYZON_PIPX} run --spec ${HORYZON_LIZARD} lizard)
else()
  set(HORYZON_LIZARD ${CMAKE_COMMAND} -E false "Falta instalar uv o pipx")
endif()
add_custom_target(complejidad COMMAND ${HORYZON_LIZARD} -C 15 -w -W nucleo/cmake/complejas.txt nucleo/src fondo
  WORKING_DIRECTORY ${CMAKE_SOURCE_DIR}/.. USES_TERMINAL VERBATIM)

add_custom_target(calidad)
add_dependencies(calidad asan tsan memcheck tidy cppcheck complejidad)
