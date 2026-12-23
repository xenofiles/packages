use xenofile;
#
name 'pkg-config';
kind 'binary';
homepage 'https://freedesktop.org/wiki/Software/pkg-config/';
description 'A helper tool used when compiling applications and libraries.';
#
my $IS_UNIX = sub ($ctx) { $ctx->host_abi->is_plat(qw[macosx linux bsd]) };
#
add_urls 'https://pkgconfig.freedesktop.org/releases/pkg-config-$(version).tar.gz',
    'http://fresh-center.net/linux/misc/pkg-config-$(version).tar.gz', when => $IS_UNIX;
#
add_version
    '0.29.2' => '6fc69c01688c9458a57eb9a1664c9aba372ccda420a02bf4429fe610e7e7d591',
    when     => $IS_UNIX;
#
add_extsources 'pacman::pkg-config', when => { subhost => 'msys' };
#
on_check sub ($ctx) {
    die "pkg-config only supports macosx, linux, bsd, or msys\n"
        unless $ctx->is_plat(qw[macosx linux bsd]) || $ctx->is_subhost('msys');
};
on_install sub ($ctx) {
    return if $ctx->is_subhost('msys');
    #
    my @pcpath = ( '/usr/local/lib/pkgconfig', '/usr/lib/pkgconfig', '/usr/share/pkgconfig' );
    if ( $ctx->is_linux && $ctx->is_arch('x64') ) {
        push @pcpath, '/usr/lib64/pkgconfig', '/usr/lib/x86_64-linux-gnu/pkgconfig';
    }
    if ( $ctx->is_macos ) {
        my ( $major, $minor ) = ( `sw_vers -productVersion 2>/dev/null` =~ /^(\d+)\.(\d+)/ );
        if ( defined $major ) {
            push @pcpath, "/usr/local/Homebrew/Library/Homebrew/os/mac/pkgconfig/$major.$minor";
        }
    }
    #
    my @configs = (
        '--disable-werror',     '--disable-compile-warnings', '--disable-debug', '--disable-host-tool',
        '--with-internal-glib', '--with-pc-path=' . join( ':', @pcpath )
    );
    my @cflags = ( '-Wno-int-conversion', '-std=gnu99' );
    my @ldflags;
    if ( $ctx->abi->os eq 'openbsd' ) {
        # OpenBSD: iconv lives in ports libiconv (not in base libc on this runner config).
        push @configs, '--with-libiconv=gnu';
        push @cflags,  '-I/usr/local/include';
        push @ldflags, '-L/usr/local/lib';
    }
    $ctx->autotools_install( \@configs, cflags => \@cflags, ( @ldflags ? ( ldflags => \@ldflags ) : () ) );
};
on_test sub ($ctx) {
    $ctx->run( 'pkg-config', '--version' );
};
