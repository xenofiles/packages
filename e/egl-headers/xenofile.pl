use v5.40;
use File::Spec;
use xenofile;
use Xeno::Util;
#
name 'egl-headers';
kind 'header_only';
homepage 'https://github.com/KhronosGroup/EGL-Registry';
description 'EGL API and Extension Registry';
license 'MIT';
#
add_urls 'https://github.com/KhronosGroup/EGL-Registry.git';
add_version '2023.12.16' => 'a03692eea13514d9aef01822b2bc6575fcabfac2';
#
on_install sub ($ctx) {
    my $inc = File::Spec->catdir( $ctx->stage_dir, 'include' );
    for my $sub (qw[EGL KHR]) {
        my $src = File::Spec->catdir( $ctx->src_dir, 'api', $sub );
        die "Missing expected header directory '$src'\n" unless -d $src;
        Xeno::Util::copy_tree( $src, File::Spec->catdir( $inc, $sub ) );
    }
};
#
on_test sub ($ctx) {
    $ctx->check_csnippets( <<'C', includes => 'EGL/egl.h' );
void test(void) {
    int version = EGL_VERSION;
    (void)version;
}
C
};
