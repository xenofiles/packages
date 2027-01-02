use File::Copy;
use File::Spec;
use Xeno::Util;
use xenofile;
#
name 'sokol';
kind 'header_only';
homepage 'https://github.com/floooh/sokol';
description 'Simple STB-style cross-platform libraries for C and C++, written in C.';
license 'zlib';
#
add_urls 'https://github.com/floooh/sokol.git', alias => 'github';
add_versions 'github:2022.02.10' => 'e8931e4399a0eb4bf026120d7bdb89825815af9e';
add_versions 'github:2023.01.27' => 'dc6814bdecd277366a650b6b0b744b52bb9131e5';
add_versions 'github:2024.07.10' => '7b20c1936229370277d1c61bde950bce194de584';
add_versions 'github:2024.12.08' => 'a94f66a4823cabe63374c93c502331e83642b70f';
add_versions 'github:2025.03.20' => '5c97c9ad38210b87581ac333ba060ab51d17c35e';
add_versions 'github:2026.09.14' => '5ee4b0b381e747884fdcf50c062369afc66c4f54';
#
on_install sub ($ctx) {
    my $inc  = File::Spec->catdir( $ctx->stage_dir, 'include' );
    my $util = File::Spec->catdir( $inc,            'util' );
    Xeno::Util::ensure_dir($_) for ( $inc, $util );
    for my $f ( glob( File::Spec->catfile( $ctx->src_dir, '*.h' ) ) ) {
        my ($base) = ( File::Spec->splitpath($f) )[2];
        File::Copy::copy( $f, File::Spec->catfile( $inc, $base ) ) or die "copy failed: $!\n";
    }
    for my $f ( glob( File::Spec->catfile( $ctx->src_dir, 'util', '*.h' ) ) ) {
        my ($base) = ( File::Spec->splitpath($f) )[2];
        File::Copy::copy( $f, File::Spec->catfile( $util, $base ) ) or die "copy failed: $!\n";
    }
};
#
on_test sub ($ctx) {
    die "sargs_setup test failed\n" unless $ctx->has_cfuncs( 'sargs_setup', includes => 'sokol_args.h', defines => 'SOKOL_IMPL' );
};
