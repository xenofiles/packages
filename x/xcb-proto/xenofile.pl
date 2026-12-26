use v5.40;
use File::Spec;
use xenofile;
#
name 'xcb-proto';
homepage 'https://www.x.org/';
description 'X.Org: XML-XCB protocol descriptions for libxcb code generation';
license 'MIT';
#
add_urls 'https://xorg.freedesktop.org/archive/individual/proto/xcb-proto-$(version).tar.gz',
    'https://xcb.freedesktop.org/dist/xcb-proto-$(version).tar.gz';
#
add_versions
    '1.13'   => '0698e8f596e4c0dbad71d3dc754d95eb0edbb42df5464e0f782621216fa33ba7',
    '1.14'   => '1c3fa23d091fb5e4f1e9bf145a902161cec00d260fabf880a7a248b02ab27031',
    '1.14.1' => '85cd21e9d9fbc341d0dbf11eace98d55d7db89fda724b0e598855fcddf0944fd',
    '1.16.0' => 'd9c7f010b1105fc3858bf07b5169b2dd8e7493c6652b1fe45f3321d874f291d7',
    '1.17.0' => '392d3c9690f8c8202a68fdb89c16fd55159ab8d65000a6da213f4a1576e97a16';
#
add_extsources 'pkgconfig::xcb-proto';
#
on_check sub ($ctx) {
    die "xcb-proto is not supported on " . $ctx->plat . "\n" unless $ctx->is_plat(qw[macosx linux bsd cygwin]) || $ctx->is_cross;
};
#
on_load sub ($ctx) {
    if ( $ctx->is_plat(qw[macosx linux bsd cygwin]) || $ctx->is_cross ) {
        $ctx->add_requires_tool( 'pkg-config', 'python@^3.0' );
    }
};
#
on_install sub ($ctx) {
    my $py     = $ctx->tool_bin( 'python', 'python3' ) // $ctx->tool_bin('python') // 'python3';
    my $py_ver = do {
        local %ENV = %{ $ctx->env };
        my ( $o, $rc ) = Xeno::Util::capture_cmd( $py, '-c', 'import sys; print("%d.%d" % sys.version_info[:2])' );
        $rc == 0 && defined $o ? ( $o =~ s/\s+\z//r ) : undef;
    };
    my @configs = (
        '--sysconfdir=' . File::Spec->catdir( $ctx->stage_dir, 'etc' ), '--localstatedir=' . File::Spec->catdir( $ctx->stage_dir, 'var' ),
        '--disable-silent-rules',                                       "PYTHON=$py"
    );
    if ( defined $py_ver ) {
        my $sp = File::Spec->catdir( $ctx->stage_dir, 'lib', "python$py_ver", 'site-packages' );
        push @configs, "am_cv_python_pythondir=$sp", "am_cv_python_pyexecdir=$sp";
    }
    $ctx->autotools_install( \@configs );
};
#
on_test sub ($ctx) {
    $ctx->run_tool( 'pkg-config', '--exists', 'xcb-proto' );
};
