use v5.40;
use xenofile;
#
name 'opengl';
kind 'meta';
homepage 'https://opengl.org/';
description 'OpenGL - The Industry Standard for High Performance Graphics';
#
add_version '1.0' => {};
#
add_extsources 'cmake::OpenGL', 'cmake::GL', 'pkgconfig::opengl', 'pkgconfig::gl', when => { plat => [qw(linux bsd)] };
add_extsources 'apt::libopengl-dev', when => { plat => 'linux' };
#
on_fetch sub ( $ctx, $opt ) {
    if ( $ctx->is_plat('macosx') ) {
        return { version => '1.0', kind => 'meta', frameworks => ['OpenGL'], defines => ['GL_SILENCE_DEPRECATION'] };
    }
    if ( $ctx->is_plat(qw[windows mingw msys]) ) {
        return { version => '1.0', kind => 'meta', libs => ['opengl32'] };
    }
    if ( $ctx->is_plat(qw[linux bsd]) ) {
        require Xeno::Probe;
        my $probe = Xeno::Probe->new( target_abi => $ctx->abi, host_abi => $ctx->host_abi );
        my $r     = $probe->probe_system( 'opengl', includes => 'GL/gl.h', links => 'GL' );
        if ( defined $r ) {
            my $h = $r->to_hash;
            $h->{version} //= '1.0';
            return $h;
        }
    }
    return undef;
};
#
on_check sub ($ctx) {
    if ( $ctx->is_plat(qw[linux bsd]) ) {
        die "OpenGL system library (libGL / GL/gl.h) not found; install libopengl-dev / libgl1-mesa-dev\n";
    }
};
#
on_load sub ($ctx) {
    if ( $ctx->is_plat('macosx') ) {
        $ctx->add_frameworks('OpenGL');
        $ctx->add_defines('GL_SILENCE_DEPRECATION');
    }
    elsif ( $ctx->is_plat(qw[windows mingw msys]) ) {
        $ctx->add_syslinks('opengl32');
    }
};
