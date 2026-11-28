# i386 loader CMake file

add_compile_options(-m16)

add_executable(loader.elf EXCLUDE_FROM_ALL
  init.S
)
target_link_options(loader.elf PRIVATE
  -T ${CMAKE_CURRENT_SOURCE_DIR}/loader.ld)

set(LOADER_BIN "${CMAKE_CURRENT_BINARY_DIR}/loader.bin")

add_custom_command(
  OUTPUT "${LOADER_BIN}"
  COMMAND ${CMAKE_OBJCOPY} -O binary $<TARGET_FILE:loader.elf> "${LOADER_BIN}"
  DEPENDS loader.elf
  VERBATIM
  COMMENT "Creating loader binary file ..."
)

add_custom_target(loader_bin
  DEPENDS "${LOADER_BIN}")

set_property(TARGET loader_bin
  PROPERTY file "${LOADER_BIN}")
