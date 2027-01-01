use v5.40;
use File::Copy ();
use File::Spec ();
use xenofile;
#
name 'pkg-config';
kind 'binary';
homepage 'https://freedesktop.org/wiki/Software/pkg-config/';
description 'A helper tool used when compiling applications and libraries.';
license 'GPL-2.0-or-later';    # Windows/Cygwin build pkgconf (ISC) as a drop-in replacement
#
my $IS_AUTOTOOLS = sub ($ctx) { $ctx->host_abi->is_plat(qw[macosx linux bsd]) };
my $IS_PKGCONF   = sub ($ctx) { $ctx->host_abi->is_plat(qw[windows cygwin]) };
#
# Prefer existing system binary or package manager provider
add_extsources 'system::pkg-config';
add_extsources 'brew::pkg-config',   when => { plat => 'macosx' };
add_extsources 'apt::pkg-config',    when => { plat => 'linux' };
add_extsources 'pacman::pkg-config', when => sub ($ctx) { $ctx->is_subhost('msys') || $ctx->is_plat('cygwin') };
#
# macOS / Linux / BSD: freedesktop pkg-config
add_urls 'https://pkgconfig.freedesktop.org/releases/pkg-config-$(version).tar.gz',
    'http://fresh-center.net/linux/misc/pkg-config-$(version).tar.gz', when => $IS_AUTOTOOLS;
add_version
    '0.29.2' => '6fc69c01688c9458a57eb9a1664c9aba372ccda420a02bf4429fe610e7e7d591',
    when     => $IS_AUTOTOOLS;
#
# Windows / Cygwin: pkgconf (Meson + Ninja, zero deps, avoids ancient internal glib)
add_urls 'https://github.com/pkgconf/pkgconf.git', alias => 'github', when => $IS_PKGCONF;
add_version 'github:2.5.1' => 'pkgconf-2.5.1', when => $IS_PKGCONF;
add_tool_deps 'meson', 'ninja', when => $IS_PKGCONF;
#
on_check sub ($ctx) {
    die "pkg-config only supports macosx, linux, bsd, cygwin, or windows\n" unless $IS_AUTOTOOLS->($ctx) || $IS_PKGCONF->($ctx);
};
#
on_install sub ($ctx) {
    if ( $IS_PKGCONF->($ctx) ) {
        $ctx->add_env( 'PATH', 'bin' );
        $ctx->meson_install( ['-Dtests=disabled'] );
        my $bindir    = File::Spec->catdir( $ctx->stage_dir, 'bin' );
        my $pkgconf   = File::Spec->catfile( $bindir, 'pkgconf.exe' );
        my $pkgconfig = File::Spec->catfile( $bindir, 'pkg-config.exe' );
        die "Expected '$pkgconf' after pkgconf build\n" unless -f $pkgconf;
        File::Copy::copy( $pkgconf, $pkgconfig ) or die "Failed to copy '$pkgconf' to '$pkgconfig': $!\n";
        return;
    }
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
    elsif ( $ctx->is_plat( 'freebsd', 'dragonfly' ) ) {
        push @pcpath, '/usr/local/libdata/pkgconfig', '/usr/libdata/pkgconfig';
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
    my $exe_ext = ( $ctx->is_windows || $ctx->is_plat('cygwin') ) ? '.exe' : '';
    my $exe     = File::Spec->catfile( $ctx->stage_dir, 'bin', "pkg-config$exe_ext" );
    die "Missing built pkg-config binary at '$exe'\n" unless -f $exe;
    $ctx->run( $exe, '--version' );
};
