use v5.40;
use xenofile;
#
name 'tiny-process-library';
homepage 'https://gitlab.com/eidheim/tiny-process-library';
description 'A small platform independent library making it simple to create and stop new processes in C++';
license 'MIT';
driver 'cmake';
#
add_urls 'https://gitlab.com/eidheim/tiny-process-library/-/archive/$(version)/tiny-process-library-$(version).tar.gz',
    'https://gitlab.com/eidheim/tiny-process-library.git';
add_versions 'v2.0.4' => 'b99dcb51461323b8284a7762ad105c159b88cdcce0c2cc183e4f474f80ef1f1a';
#
add_tool_deps 'cmake';
#
on_install sub ($ctx) {
    my @configs = ('-DBUILD_TESTING=OFF');
    push @configs, '-DCMAKE_WINDOWS_EXPORT_ALL_SYMBOLS=ON' if $ctx->is_shared && $ctx->is_windows;
    $ctx->cmake_install( \@configs );
};
#
on_test sub ($ctx) {
    $ctx->has_cxxtypes( 'TinyProcessLib::Process', includes => 'process.hpp', cxxflags => ['-std=c++11'] ) or
        die "TinyProcessLib::Process type test failed\n";
};
