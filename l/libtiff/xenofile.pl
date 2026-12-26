use v5.40;
use xenofile;
#
name 'libtiff';
homepage 'http://www.simplesystems.org/libtiff/';
description 'TIFF Library and Utilities.';
license 'libtiff';
driver 'cmake';
#
add_urls 'https://gitlab.com/libtiff/libtiff/-/archive/$(version)/libtiff-$(version).tar.gz', 'https://gitlab.com/libtiff/libtiff.git';
#
add_versions
    'v4.1.0' => 'fddd8838e7e57ba20a93b17706c3f9fe68c8711a6321f04b9ce9a9c24196ac74',
    'v4.2.0' => 'f87463ac8984b43e8dd84a04c14816f5f217796d9f1f459756239c499857e75a',
    'v4.3.0' => '5abe48cb2ea469fefb36d85718ddb1b9f28f95c87063e006696c83f23f5b8e41',
    'v4.4.0' => 'd118fc97748333ae6c53302ea06584148b72e128e924253d346b802d2a80a567',
    'v4.6.0' => 'fdd1a2a35b20734a5232527a81d7365eb66e54732bfc44474a3124bcb85221c7';
#
add_configs tools => { type => 'bool', default => false, description => 'build TIFF tools' };
add_configs zlib  => { type => 'bool', default => false, description => 'use zlib (required for Deflate compression)' };
add_configs libdeflate =>
    { type => 'bool', default => false, description => 'use libdeflate (optional for faster Deflate support, still requires zlib)' };
add_configs jpeg => { type => 'bool', default => false, description => 'use libjpeg (required for JPEG compression)' };
add_configs zstd => { type => 'bool', default => false, description => 'use libzstd (required for ZSTD compression)' };
add_configs webp => { type => 'bool', default => false, description => 'use libwebp (required for WEBP compression)' };
#
add_extsources 'pkgconfig::libtiff-4';
add_extsources 'brew::libtiff', when => { plat => 'macosx' };
add_tool_deps 'cmake';
#
my %CONFIGDEPS = ( zlib => 'zlib', libdeflate => 'libdeflate', jpeg => 'libjpeg-turbo', zstd => 'zstd', webp => 'libwebp' );
#
on_check sub ($ctx) {
    die "libtiff does not support cross-compilation\n" if $ctx->is_cross;
};
#
on_load sub ($ctx) {
    for my $cfg ( sort keys %CONFIGDEPS ) {
        $ctx->add_requires( $CONFIGDEPS{$cfg} ) if $ctx->option($cfg);
    }
    $ctx->add_pathenv( PATH => 'bin' ) if $ctx->option('tools');
};
#
on_install sub ($ctx) {
    $ctx->replace_in_file( 'CMakeLists.txt', 'add_subdirectory(man)',   '', plain => true );
    $ctx->replace_in_file( 'CMakeLists.txt', 'add_subdirectory(html)',  '', plain => true );
    $ctx->replace_in_file( 'CMakeLists.txt', 'add_subdirectory(test)',  '', plain => true );
    $ctx->replace_in_file( 'CMakeLists.txt', 'add_subdirectory(tools)', '', plain => true ) unless $ctx->option('tools');
    my @configs = qw[
        -Dtiff-tests=OFF
        -Dtiff-docs=OFF
        -Dlzma=OFF
        -Djbig=OFF
        -Dpixarlog=OFF
        -Dlerc=OFF
    ];

    for my $cfg ( sort keys %CONFIGDEPS ) {
        push @configs, "-D$cfg=" . ( $ctx->option($cfg) ? 'ON' : 'OFF' );
    }
    push @configs, '-Dtiff-tools=' . ( $ctx->option('tools') ? 'ON' : 'OFF' );
    $ctx->cmake_install( \@configs );
};
#
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'TIFFOpen', includes => 'tiffio.h' ) or die "TIFFOpen link test failed\n";
};
