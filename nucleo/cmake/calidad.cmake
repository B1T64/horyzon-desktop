# SPDX-License-Identifier: GPL-3.0-only
# Control de calidad:  cmake --build <carpeta> --target asan | tsan | memcheck | tidy | cppcheck | calidad
# Todos fallan si encuentran algo.
set(TERO_TAREAS 4 CACHE STRING "Trabajos a la vez en los controles")

# Un sanitizer cambia todo lo que se compila, y ASan, TSan y valgrind no pueden ir juntos: cada uno tiene su carpeta.
function(tero_sanitizer nombre cuales)
  set(dir ${CMAKE_BINARY_DIR}/${nombre})
  add_custom_target(${nombre}
    COMMAND ${CMAKE_COMMAND} -S ${CMAKE_SOURCE_DIR} -B ${dir} -G ${CMAKE_GENERATOR} -DCMAKE_BUILD_TYPE=RelWithDebInfo
      -DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER} -DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}
      -DTERO_SANITIZAR=${cuales} -DTERO_SYSROOT=${TERO_SYSROOT} ${ARGN}
      -DFETCHCONTENT_SOURCE_DIR_JSON=${json_SOURCE_DIR} -DFETCHCONTENT_SOURCE_DIR_CATCH2=${Catch2_SOURCE_DIR}
      -DFETCHCONTENT_SOURCE_DIR_RAPIDCHECK=${rapidcheck_SOURCE_DIR}
    COMMAND ${CMAKE_COMMAND} --build ${dir} --target tero pruebas -j ${TERO_TAREAS}
    COMMAND ${CMAKE_CTEST_COMMAND} --test-dir ${dir} --output-on-failure
    USES_TERMINAL VERBATIM)
endfunction()
tero_sanitizer(asan address,undefined)
tero_sanitizer(tsan thread)
# Sin sanitizer y corriendo las pruebas adentro de valgrind: ve la memoria sin inicializar, que ASan no.
string(JOIN "$<SEMICOLON>" TERO_MEMCHECK valgrind --quiet --error-exitcode=1 --track-origins=yes --leak-check=full --errors-for-leak-kinds=definite)
tero_sanitizer(memcheck "" "-DCMAKE_TEST_LAUNCHER=${TERO_MEMCHECK}")

# Las pruebas no: cppcheck no entiende las funciones que llenan una lista por referencia, y Catch2 hace lentísimo a clang-tidy.
file(GLOB TERO_FUENTES CONFIGURE_DEPENDS ${CMAKE_SOURCE_DIR}/src/*.cpp)
function(tero_analizador nombre programa)
  find_program(TERO_${nombre} ${programa})
  if(TERO_${nombre})
    add_custom_target(${nombre} COMMAND ${TERO_${nombre}} ${ARGN} WORKING_DIRECTORY ${CMAKE_SOURCE_DIR} USES_TERMINAL VERBATIM)
  else()
    add_custom_target(${nombre} COMMAND ${CMAKE_COMMAND} -E echo "Falta instalar ${programa}" COMMAND ${CMAKE_COMMAND} -E false VERBATIM)
  endif()
  add_dependencies(${nombre} nucleo) # para que existan las cabeceras de los protocolos
endfunction()
tero_analizador(tidy run-clang-tidy -quiet -p ${CMAKE_BINARY_DIR} -j ${TERO_TAREAS} ${TERO_FUENTES})
tero_analizador(cppcheck cppcheck --quiet --std=c++23 --language=c++ --enable=warning,performance,portability --inline-suppr
  --suppress=missingInclude --suppress=missingIncludeSystem
  --suppress=iterateByValue # recorrer un json como texto siempre crea una copia
  --error-exitcode=1 -j ${TERO_TAREAS} -I src ${TERO_FUENTES})

add_custom_target(calidad)
add_dependencies(calidad asan tsan memcheck tidy cppcheck)
