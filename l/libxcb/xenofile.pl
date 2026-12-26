use v5.40;
use xenofile;
#
name 'libxcb';
homepage 'https://www.x.org/';
description 'X.Org: Interface to the X Window System protocol';
license 'MIT';
#
add_urls( 'https://xcb.freedesktop.org/dist/libxcb-$(version).tar.gz', 'https://www.x.org/archive/individual/lib/libxcb-$(version).tar.gz' );
add_version '1.17.0' => '2c69287424c9e2128cb47ffe92171e10417041ec2963bceafb65cb3fcf8f0b85';
add_version '1.16'   => 'bc0f75f84b28e6496a19a1d094d7e47def861a50cb7cce5b23b62eecdc2a4479';
add_version '1.14'   => '2c7fcddd1da34d9b238c9caeda20d3bd7486456fc50b3cc6567185dbd5b0ad02';
add_version '1.13.1' => 'f09a76971437780a602303170fd51b5f7474051722bc39d566a272d2c4bde1b5';
#
my %COMPONENTS = (
    composite     => { apt     => 'apt::libxcb-composite0-dev',  default => true },
    damage        => { apt     => 'apt::libxcb-damage0-dev',     default => true },
    dpms          => { apt     => 'apt::libxcb-dpms0-dev',       default => true },
    dri2          => { apt     => 'apt::libxcb-dri2-0-dev',      default => true },
    dri3          => { apt     => 'apt::libxcb-dri3-dev',        default => true },
    present       => { apt     => 'apt::libxcb-present-dev',     default => true },
    glx           => { apt     => 'apt::libxcb-glx0-dev',        default => true },
    randr         => { apt     => 'apt::libxcb-randr0-dev',      default => true },
    record        => { apt     => 'apt::libxcb-record0-dev',     default => true },
    render        => { apt     => 'apt::libxcb-render0-dev',     default => true },
    resource      => { apt     => 'apt::libxcb-xrm-dev',         default => true },
    screensaver   => { apt     => 'apt::libxcb-screensaver-dev', default => true },
    shape         => { apt     => 'apt::libxcb-shape0-dev',      default => true },
    shm           => { apt     => 'apt::libxcb-shm0-dev',        default => true },
    sync          => { apt     => 'apt::libxcb-sync0-dev',       default => true },
    xevie         => { apt     => 'apt::libxcb-xevie0-dev',      default => true },
    'xfree86-dri' => { apt     => 'apt::libxcb-xfreedri0-dev',   default => true },
    xfixes        => { apt     => 'apt::libxcb-xfixes0-dev',     default => true },
    xinerama      => { apt     => 'apt::libxcb-xinerama0-dev',   default => true },
    xinput        => { apt     => 'apt::libxcb-xinput-dev',      default => true },
    xkb           => { apt     => 'apt::libxcb-xkb-dev',         default => true },
    xprint        => { apt     => 'apt::libxcb-xprint0-dev',     default => false },
    selinux       => { default => false },
    xtest         => { apt     => 'apt::libxcb-xtest0-dev', default => true },
    xv            => { apt     => 'apt::libxcb-xv0-dev',    default => true },
    xvmc          => { apt     => 'apt::libxcb-xvmc0-dev',  default => true },
    ge            => { default => true }
);
#
add_configs shared => { type => 'bool', default => sub ($ctx) { $ctx->abi->is_shared }, description => 'Build shared library' };
for my $cname ( sort keys %COMPONENTS ) {
    my $def = $COMPONENTS{$cname}{default};
    add_configs $cname =>
        { type => 'bool', default => $def, description => "Enable $cname submodule (default is " . ( $def ? 'true' : 'false' ) . ').' };
}
#
add_extsources 'pkgconfig::xcb', when => sub ($ctx) { !$ctx->is_windows };
add_extsources 'apt::libxcb1-dev', 'pacman::libxcb', when => { plat => 'linux' };
#
my sub _is_unix_build ($ctx) {
    return $ctx->is_plat(qw[macosx linux bsd]) || ( $ctx->is_cross && !$ctx->is_windows && !$ctx->is_android && !$ctx->is_wasm );
}
#
on_check sub ($ctx) {
    die "libxcb is not supported on Windows\n" if $ctx->is_windows;
};
#
on_load sub ($ctx) {
    $ctx->add_requires( 'libxau', 'libxdmcp', configs => { shared => $ctx->is_shared } );
    $ctx->add_requires_tool( 'pkg-config', 'python@^3.0' );
    if ( _is_unix_build($ctx) ) {
        $ctx->add_requires( 'xcb-proto', 'libpthread-stubs' );
    }
};
#
on_install sub ($ctx) {
    my $py      = $ctx->tool_bin( 'python', 'python3' ) // $ctx->tool_bin('python') // 'python3';
    my @configs = (
        '--sysconfdir=' . $ctx->stage_dir . '/etc', '--localstatedir=' . $ctx->stage_dir . '/var',
        '--disable-dependency-tracking',            '--disable-silent-rules',
        '--enable-devel-docs=no',                   '--with-doxygen=no',
        "PYTHON=$py",                               '--enable-shared=' . ( $ctx->is_shared ? 'yes' : 'no' )
    );
    if ( $ctx->is_linux && ( !defined( $ctx->option('pic') ) || $ctx->option('pic') ) ) {
        push @configs, '--with-pic';
    }
    for my $cname ( sort keys %COMPONENTS ) {
        push @configs, sprintf( '--enable-%s=%s', $cname, $ctx->option($cname) ? 'yes' : 'no' );
    }
    my %drv_opts;
    if ( $ctx->is_plat('macosx') && $ctx->is_cross ) {
        my $arch_flag = '-arch ' . ( $ctx->is_arch('a64') ? 'arm64' : 'x86_64' );
        %drv_opts = ( cflags => $arch_flag, ldflags => $arch_flag );
    }
    $ctx->autotools_install( \@configs, %drv_opts );
};
#
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'xcb_connect', includes => 'xcb/xcb.h' ) or die "xcb_connect check failed\n";
};
