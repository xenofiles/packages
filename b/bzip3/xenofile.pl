use xenofile;
#
name 'bzip3';
homepage 'https://github.com/kspalaiologos/bzip3';
description 'A better and stronger spiritual successor to BZip2.';
license 'LGPL-3.0';
#
add_urls 'https://github.com/kspalaiologos/bzip3/archive/refs/tags/$(version).tar.gz', 'https://github.com/kspalaiologos/bzip3.git';
#
add_versions
    '1.5.4' => 'c4ff6bfe4a8a9fed987a9de4d6a6f4025a991acec9559fae4853a9d99ca8d76a',
    '1.5.3' => '21eb292f70866d23ffa12fc3e4fae3fd5bb9a1341c01410dc6bbc5dd62cf2040',
    '1.5.2' => '1664d27a1ad3fdfecade917a7c2f7597cad4dbea4b1c526d3eedd7583b920bef',
    '1.5.1' => '1116c5984c87c2193f3981b53669c8cbb4ffd1b158de880be3c5ff27a35db400',
    '1.4.0' => 'd70334c19c7cce2cc6c823566b7d8968ff08a52043d518f55caebd2e407b2233';
#
add_configs 'native', description => 'Enable CPU-specific optimizations', default => false, type => 'bool';
#
add_syslinks 'pthread', when => { plat => [ 'linux', 'bsd' ] };
#
add_tool_deps 'cmake';
#
on_install sub ($ctx) {
    my @configs = (
        '-DBZIP3_BUILD_APPS=OFF',
        '-DCMAKE_BUILD_TYPE=' .         ( $ctx->is_debug                  ? 'Debug' : 'Release' ),
        '-DBUILD_SHARED_LIBS=' .        ( $ctx->is_shared                 ? 'ON'    : 'OFF' ),
        '-DBZIP3_ENABLE_ARCH_NATIVE=' . ( $ctx->option('native')          ? 'ON'    : 'OFF' ),
        '-DBZIP3_ENABLE_PTHREAD=' .     ( $ctx->is_plat( 'linux', 'bsd' ) ? 'ON'    : 'OFF' )
    );
    push @configs, '-DCMAKE_WINDOWS_EXPORT_ALL_SYMBOLS=ON' if $ctx->is_shared && $ctx->is_windows;
    $ctx->cmake_install( \@configs );
};
#
on_test sub ($ctx) {
    die "bz3_compress test failed\n" unless $ctx->has_cfuncs( 'bz3_compress', includes => 'libbz3.h' );
};
