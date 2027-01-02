use xenofile;
#
name 'nanosvg';
homepage 'https://github.com/memononen/nanosvg';
description 'Simple stupid SVG parser';
license 'zlib';
#
add_urls 'https://github.com/memononen/nanosvg.git', alias => 'github';
add_versions 'github:2022.07.09' => '7e37e00ef4c46c122e2948c5dd6d162271dc4f0c';
#
add_tool_deps 'cmake';
add_includedirs 'include', 'include/nanosvg';
#
on_install sub ($ctx) {
    my @configs = ( '-DCMAKE_BUILD_TYPE=' . ( $ctx->is_debug ? 'Debug' : 'Release' ), '-DBUILD_SHARED_LIBS=' . ( $ctx->is_shared ? 'ON' : 'OFF' ) );
    push @configs, '-DCMAKE_WINDOWS_EXPORT_ALL_SYMBOLS=ON' if $ctx->is_windows && $ctx->is_shared;
    $ctx->cmake_install( \@configs );
};
#
on_test sub ($ctx) {
    die "nsvgParseFromFile test failed\n" unless $ctx->has_cfuncs( 'nsvgParseFromFile', includes => 'nanosvg.h' );
};
