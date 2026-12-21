use xenofile;
use File::Copy qw[copy];
use File::Spec ();
#
name 'base64-zhicheng';
homepage 'https://github.com/zhicheng/base64';
description 'base64 c implementation';
license 'Public Domain';
#
add_urls 'https://github.com/zhicheng/base64.git';
add_version '2019.09.08' => '81060e3338120b43d759ee8adfe24619370c5f36';
#
add_tool_deps 'cmake';
#
on_install sub ($ctx) {
    my $def_line = '';
    if ( $ctx->is_windows && $ctx->is_shared ) {
        copy( $ctx->asset_path('base64.def'), File::Spec->catfile( $ctx->src_dir, 'base64.def' ) ) or die "Failed to copy port/base64.def: $!\n";
        $def_line = ' base64.def';
    }
    #
    my $cmake = <<"CMAKE";
cmake_minimum_required(VERSION 3.16)
project(base64 C)
set(CMAKE_C_STANDARD 99)
add_library(base64 base64.c$def_line)
target_include_directories(base64 PUBLIC \$<BUILD_INTERFACE:\${CMAKE_CURRENT_SOURCE_DIR}> \$<INSTALL_INTERFACE:include>)
install(TARGETS base64 ARCHIVE DESTINATION lib LIBRARY DESTINATION lib RUNTIME DESTINATION bin)
install(FILES base64.h DESTINATION include)
CMAKE
    Xeno::Util::write_text( File::Spec->catfile( $ctx->src_dir, 'CMakeLists.txt' ), $cmake );
    $ctx->cmake_install;
};
on_test sub ($ctx) {
    $ctx->check_csnippets(
        <<~'C',
            #include <base64.h>
            #include <stdlib.h>
            int main(void) {
                const unsigned char encode[] = "foobar";
                unsigned int encodelen = 6;
                char *encode_out = (char*)malloc(BASE64_ENCODE_OUT_SIZE(encodelen));
                if (encode_out) {
                    base64_encode(encode, encodelen, encode_out);
                    free(encode_out);
                }
                return 0;
            }
            C
        cflags => ( $ctx->is_msvc ? () : ['-std=c99'] )
    );
};
