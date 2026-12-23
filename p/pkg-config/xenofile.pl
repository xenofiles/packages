use v5.40;
use File::Spec ();
use xenofile;
#
name 'pkg-config';
kind 'binary';
homepage 'https://freedesktop.org/wiki/Software/pkg-config/';
description 'A helper tool used when compiling applications and libraries.';
license 'GPL-2.0-or-later';
#
# Prefer existing system binary or package manager provider
add_extsources 'system::pkg-config';
add_extsources 'brew::pkg-config',   when => { plat => 'macosx' };
add_extsources 'apt::pkg-config',    when => { plat => 'linux' };
add_extsources 'pacman::pkg-config', when => sub ($ctx) { $ctx->is_subhost('msys') || $ctx->is_plat('cygwin') };
#
my $IS_UNIX = sub ($ctx) { $ctx->host_abi->is_plat(qw[macosx linux bsd cygwin]) || $ctx->is_subhost('msys') };
#
add_urls 'https://pkgconfig.freedesktop.org/releases/pkg-config-$(version).tar.gz',
    'http://fresh-center.net/linux/misc/pkg-config-$(version).tar.gz', when => $IS_UNIX;
#
add_version
    '0.29.2' => '6fc69c01688c9458a57eb9a1664c9aba372ccda420a02bf4429fe610e7e7d591',
    when     => $IS_UNIX;
#
on_check sub ($ctx) {
    die "pkg-config only supports macosx, linux, bsd, cygwin, or msys\n"
        unless $ctx->is_plat(qw[macosx linux bsd cygwin]) || $ctx->is_subhost('msys');
};
#
on_install sub ($ctx) {
    return if $ctx->is_subhost('msys');
    my @pcpath = ( '/usr/local/lib/pkgconfig', '/usr/local/share/pkgconfig', '/usr/lib/pkgconfig', '/usr/share/pkgconfig' );
    if ( $ctx->is_linux ) {
        if ( $ctx->is_arch('x64') ) {
            push @pcpath, '/usr/lib64/pkgconfig', '/usr/lib/x86_64-linux-gnu/pkgconfig';
        }
        elsif ( $ctx->is_arch('a64') ) {
            push @pcpath, '/usr/lib/aarch64-linux-gnu/pkgconfig';
        }
    }
    elsif ( $ctx->is_apple ) {
        push @pcpath, '/opt/homebrew/lib/pkgconfig', '/opt/homebrew/share/pkgconfig';
        my ( $major, $minor ) = ( `sw_vers -productVersion 2>/dev/null` =~ /^(\d+)\.(\d+)/ );
        if ( defined $major ) {
            push @pcpath, "/usr/local/Homebrew/Library/Homebrew/os/mac/pkgconfig/$major.$minor",
                "/opt/homebrew/Library/Homebrew/os/mac/pkgconfig/$major.$minor";
        }
    }
    my @configs = (
        '--disable-werror',     '--disable-compile-warnings', '--disable-debug', '--disable-host-tool',
        '--with-internal-glib', '--with-pc-path=' . join( ':', @pcpath )
    );
    my @cflags = ( '-Wno-int-conversion', '-Wno-incompatible-pointer-types', '-Wno-implicit-function-declaration', '-std=gnu99' );
    my @ldflags;
    if ( $ctx->abi->os eq 'openbsd' ) {
        push @configs, '--with-libiconv=gnu';
        push @cflags,  '-I/usr/local/include';
        push @ldflags, '-L/usr/local/lib';
    }
    $ctx->autotools_install( \@configs, cflags => \@cflags, ( @ldflags ? ( ldflags => \@ldflags ) : () ) );
};
#
on_test sub ($ctx) {
    my $exe = File::Spec->catfile( $ctx->stage_dir, 'bin', $ctx->is_windows ? 'pkg-config.exe' : 'pkg-config' );
    $exe = 'pkg-config' unless -f $exe;
    $ctx->run( $exe, '--version' );
};
