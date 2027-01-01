cmake_minimum_required(VERSION 3.16)
project(bzip2 C)

option(ENABLE_TOOLS "Build bzip2 CLI tools" ON)

set(CMAKE_C_STANDARD 90)

add_library(bz2
    blocksort.c
    bzlib.c
    compress.c
    crctable.c
    decompress.c
    huffman.c
    randtable.c
)
target_include_directories(bz2 PUBLIC
    $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}>
    $<INSTALL_INTERFACE:include>
)
target_compile_options(bz2 PRIVATE
    $<$<C_COMPILER_ID:Clang,AppleClang>:-Wno-error=int-conversion>
)
if(EMSCRIPTEN)
    target_compile_definitions(bz2 PRIVATE BZ_STRICT_ANSI)
endif()
if(WIN32 AND BUILD_SHARED_LIBS)
    target_sources(bz2 PRIVATE libbz2.def)
    if(MSVC)
        set_target_properties(bz2 PROPERTIES PREFIX "lib" OUTPUT_NAME "bz2")
    endif()
endif()

install(TARGETS bz2
    RUNTIME DESTINATION bin
    LIBRARY DESTINATION lib
    ARCHIVE DESTINATION lib
)
install(FILES bzlib.h DESTINATION include)

if(ENABLE_TOOLS)
    add_executable(bzip2 bzip2.c)
    target_link_libraries(bzip2 PRIVATE bz2)

    add_executable(bzip2recover bzip2recover.c)
    target_link_libraries(bzip2recover PRIVATE bz2)

    install(TARGETS bzip2 bzip2recover RUNTIME DESTINATION bin)
endif()
