use v5.40;
use File::Spec;
use xenofile;
use Xeno::Util;
#
name 'opengl-headers';
kind 'header_only';
homepage 'https://github.com/KhronosGroup/OpenGL-Registry/';
description 'OpenGL, OpenGL ES, and OpenGL ES-SC API and Extension Registry';
license 'MIT';
#
add_urls 'https://github.com/KhronosGroup/OpenGL-Registry.git';
add_version '2024.01.04' => 'ca491a0576d5c026f06ebe29bfac7cbbcf1e8332';
#
add_deps 'egl-headers';
#
on_install sub ($ctx) {
    my $api = File::Spec->catdir( $ctx->src_dir,   'api' );
    my $inc = File::Spec->catdir( $ctx->stage_dir, 'include' );
    die "Missing expected header directory '$api'\n" unless -d $api;
    Xeno::Util::copy_tree( $api, $inc );
};
#
on_test sub ($ctx) {
    $ctx->check_csnippets( <<'C', includes => 'GLES3/gl3.h' );
void test(void) {
    int version = GL_VERSION;
    (void)version;
}
C
};
