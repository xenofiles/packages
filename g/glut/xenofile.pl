use xenofile;
#
name 'glut';
kind 'header_only';
homepage 'https://www.opengl.org/resources/libraries/glut/';
description 'OpenGL utility toolkit';
#
add_deps 'freeglut', when => sub ($ctx) { !$ctx->is_darwin };
#
on_check sub ($ctx) {
    die "glut only supports windows, mingw, macosx, or linux\n" unless $ctx->is_plat(qw[windows mingw macosx linux]);
};
#
on_fetch sub ( $ctx, $opt = {} ) {
    if ( $ctx->is_darwin ) {
        return { kind => 'library', frameworks => [ 'GLUT', 'OpenGL' ], defines => ['GL_SILENCE_DEPRECATION'] };
    }
    return undef;
};
#
on_install sub ($ctx) {

    # Meta/wrapper package: keeps freeglut dependency available
};
