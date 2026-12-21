use xenofile;
#
name 'cppast';
homepage 'https://github.com/foonathan/cppast';
description 'Library to parse and work with the C++ AST';
license 'MIT';
#
add_urls 'https://github.com/foonathan/cppast.git';
add_version '2024.06.14' => '5329e377ab9b9ab9309e9641f3fcda04366a449a';
#
add_tool_deps 'cmake';
add_deps qw[debug_assert tiny-process-library type_safe], 'llvm@16.x';
#
on_check sub ($ctx) {
    die "cppast only supports linux\n" unless $ctx->is_linux;
};
#
on_install sub ($ctx) {
    $ctx->replace_in_file( 'CMakeLists.txt',     ' OR (CMAKE_CURRENT_SOURCE_DIR STREQUAL CMAKE_SOURCE_DIR)', '',              plain => true );
    $ctx->replace_in_file( 'src/CMakeLists.txt', '-Werror -Wall -Wextra',                                    '-Wall -Wextra', plain => true );
    $ctx->cmake_install( ['-DCPPAST_BUILD_TOOL=ON'] );
};
#
on_test sub ($ctx) {
    $ctx->check_cxxsnippets(
        <<~'CPP',
            #include <cppast/libclang_parser.hpp>
            #include <iostream>

            int main() {
                cppast::cpp_entity_index index;
                cppast::simple_file_parser<cppast::libclang_parser> parser(type_safe::ref(index));
                return 0;
            }
            CPP
        cxxflags => '-std=c++11'
    );
};
