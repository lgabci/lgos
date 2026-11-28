# i386 emulator CMake file

if(!${CMAKE_READELF})
  message(FATAL_ERROR "No readelf found.")
endif()

set(sector_size 512)

set(img_hd_ext2 "hd_ext2.img")
set(img_hd_fat "hd_fat.img")
set(img_fd_ext2 "fd_ext2.img")
set(img_fd_fat "fd_fat.img")

add_custom_command(
  OUTPUT ${img_hd_ext2}
  COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/mkimg.sh"
  ${img_hd_ext2} Ext2 $<TARGET_FILE:mbr.elf> $<TARGET_FILE:ext2.elf>
  $<TARGET_PROPERTY:loader_bin,file>
  DEPENDS mkimg.sh mbr.elf ext2.elf loader_bin
  COMMENT "Creating HD Ext2 image file ..."
)

add_custom_command(
  OUTPUT ${img_hd_fat}
  COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/mkimg.sh"
  ${img_hd_fat} FAT $<TARGET_FILE:mbr.elf> $<TARGET_FILE:fat.elf>
  $<TARGET_PROPERTY:loader_bin,file>
  DEPENDS mkimg.sh mbr.elf fat.elf loader_bin
  COMMENT "Creating HD FAT image file ..."
)

add_custom_command(
  OUTPUT ${img_fd_ext2}
  COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/mkimg.sh"
  ${img_fd_ext2} Ext2 '' $<TARGET_FILE:ext2.elf>
  $<TARGET_PROPERTY:loader_bin,file>
  DEPENDS mkimg.sh ext2.elf loader_bin
  COMMENT "Creating FD Ext2 image file ..."
)

add_custom_command(
  OUTPUT ${img_fd_fat}
  COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/mkimg.sh"
  ${img_fd_fat} FAT '' $<TARGET_FILE:fat.elf>
  $<TARGET_PROPERTY:loader_bin,file>
  DEPENDS mkimg.sh fat.elf loader_bin
  COMMENT "Creating FD FAT image file ..."
)

add_custom_target(emu_hd_ext2
  COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/emu.sh" "hd" ${img_hd_ext2}
  DEPENDS ${img_hd_ext2}
  COMMENT "Running emulator on HD Ext2 image ..."
)

add_custom_target(emu_hd_fat
  COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/emu.sh" "hd" ${img_hd_fat}
  DEPENDS ${img_hd_fat}
  COMMENT "Running emulator on HD FAT image ..."
)

add_custom_target(emu_fd_ext2
  COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/emu.sh" "fd" ${img_fd_ext2}
  DEPENDS ${img_fd_ext2}
  COMMENT "Running emulator on FD Ext2 image ..."
)

add_custom_target(emu_fd_fat
  COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/emu.sh" "fd" ${img_fd_fat}
  DEPENDS ${img_fd_fat}
  COMMENT "Running emulator on FD FAT image ..."
)
