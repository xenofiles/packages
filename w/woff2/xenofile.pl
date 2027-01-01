use xenofile;
#
name 'woff2';
homepage 'https://github.com/google/woff2';
description 'Font compression reference code.';
license 'MIT';
#
add_urls 'https://github.com/google/woff2/archive/refs/tags/$(version).tar.gz', alias => 'archive';
add_urls 'https://github.com/google/woff2.git', alias => 'github', submodules => false;
#
add_versions 'archive:v1.0.2' => 'add272bb09e6384a4833ffca4896350fdb16e0ca22df68c0384773c67a175594';
#
add_patches 'v1.0.2', 'patches/missing-gcc15-header.diff', '357213b88875a61af3f83d1082129a59e6caa1ea6c25e272543d2875a1abadf4';
#
add_configs 'shared',
    description => 'Build shared library.',
    default     => false,
    type        => 'bool',
    readonly    => true,
    when        => { plat => 'windows' };
#
add_tool_deps 'cmake';
#
on_check sub ($ctx) {
    if ( $ctx->is_plat('mingw') && $ctx->is_subhost('macosx') ) {
        die "package(woff2) is unsupported on Mac OS X subhost.\n";
    }
};
#
on_load sub ($ctx) {
    if ( $ctx->is_cross || $ctx->is_plat( 'linux', 'mingw' ) ) {
        $ctx->add_requires( 'brotli', configs => { shared => true } );
    }
    else {
        $ctx->add_requires('brotli');
    }
};
#
on_install sub ($ctx) {
    my @configs = (
        '-DCMAKE_POLICY_DEFAULT_CMP0057=NEW',                             '-DCMAKE_POLICY_VERSION_MINIMUM=3.5',
        '-DCMAKE_BUILD_TYPE=' . ( $ctx->is_debug ? 'Debug' : 'Release' ), '-DBUILD_SHARED_LIBS=' . ( $ctx->is_shared ? 'ON' : 'OFF' )
    );
    $ctx->cmake_install( \@configs );
};
#
on_test sub ($ctx) {
    die "woff2 C++ snippet test failed\n"
        unless $ctx->check_cxxsnippets(
        <<~'CPP', includes => [ 'cstdint', 'woff2/output.h' ], cxxflags => '-std=c++11'
        void test() {
            uint8_t *ttf = new uint8_t[1024];
            woff2::WOFF2MemoryOut out(ttf, 1024);
            (void)out;
            delete[] ttf;
        }
        CPP
        );
};
