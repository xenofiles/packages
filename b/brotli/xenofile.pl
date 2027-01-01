use xenofile;
#
name 'brotli';
homepage 'https://github.com/google/brotli';
description 'Brotli compression format.';
license 'MIT';
#
add_urls 'https://github.com/google/brotli/archive/$(version).tar.gz', 'https://github.com/google/brotli.git';
#
add_versions
    'v1.2.1' => '98d35d11a78dc453aebb7d10c3748f3f73ff78c8267c0dc697b8631f67bf7e8f',
    'v1.2.0' => '816c96e8e8f193b40151dad7e8ff37b1221d019dbcb9c35cd3fadbfe6477dfec',
    'v1.1.0' => 'e720a6ca29428b803f4ad165371771f5398faba397edf6778837a18599ea13ff',
    'v1.0.9' => 'f9e8d81d0405ba66d181529af42a3354f838c939095ff99930da6aa9cdf6fe46';

# Fix VC C++ 12.0 BROTLI_MSVC_VERSION_CHECK calls (VC <= 2012 build failed)
add_patches 'v1.0.9', 'patches/1.0.9/common_platform.patch', '5d7363a6ed1f9a504dc7af08920cd184f0d04d1ad12d25d657364cf0a2dae6bb',
    when => { plat => 'windows' };
add_patches 'v1.0.9', 'patches/1.0.9/tool_brotli.patch', '333e2a0306cf33f2fac381aa6b81afd3d1237e7511e5cc8fe7fb760d16d01ca1',
    when => { plat => 'windows' };
#
add_links 'brotlienc', 'brotlidec', 'brotlicommon';
#
add_extsources 'pacman::brotli', when => { plat => 'mingw', subhost => 'msys' };
add_extsources 'pacman::brotli', 'apt::libbrotli-dev', when => { plat => 'linux' };
add_extsources 'brew::brotli',   when => { plat => 'macosx' };
#
add_tool_deps 'cmake';
#
on_load sub ($ctx) {
    $ctx->add_env( 'PATH', 'bin' );
};
#
on_fetch sub ( $ctx, $opt = {} ) {
    return undef unless $ctx->is_plat( 'linux', 'macosx' );
    my @found = grep {defined} map { $ctx->find_package("pkgconfig::$_") } qw[libbrotlidec libbrotlienc libbrotlicommon];
    return undef unless @found;
    return @found > 1 ? $found[0]->combine( @found[ 1 .. $#found ] ) : $found[0];
};
#
on_install sub ($ctx) {
    if ( $ctx->is_linux && ( !defined $ctx->option('pic') || $ctx->option('pic') ) ) {
        $ctx->add_cxflags('-fPIC');
    }
    my @configs = (
        '-DBROTLI_DISABLE_TESTS=ON',                                      '-DBROTLI_BUILD_TOOLS=ON',
        '-DCMAKE_BUILD_TYPE=' . ( $ctx->is_debug ? 'Debug' : 'Release' ), '-DBUILD_SHARED_LIBS=' . ( $ctx->is_shared ? 'ON' : 'OFF' )
    );
    $ctx->cmake_install( \@configs );
};
#
on_test sub ($ctx) {
    $ctx->run( 'brotli', '--version' ) unless $ctx->is_cross;
    die "brotli snippet test failed\n" unless $ctx->check_csnippets(
        <<~'C', includes => 'brotli/encode.h'
        void test(void) {
            BrotliEncoderState* s = BrotliEncoderCreateInstance(NULL, NULL, NULL);
            BrotliEncoderDestroyInstance(s);
        }
        C
    );
};
