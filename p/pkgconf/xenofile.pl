use File::Copy;
use File::Spec;
use xenofile;
#
name 'pkgconf';
kind 'binary';
homepage 'http://pkgconf.org';
description 'A program which helps to configure compiler and linker flags for development frameworks.';
license 'ISC';
#
add_urls 'https://distfiles.dereferenced.org/pkgconf/pkgconf-$(version).tar.xz',
    'https://mirror.umd.edu/gentoo/distfiles/2d/pkgconf-$(version).tar.xz', 'https://distfiles.ariadne.space/pkgconf/pkgconf-$(version).tar.xz',
    alias => 'tarball';
add_urls 'https://github.com/pkgconf/pkgconf.git', alias => 'git';
#
add_versions
    'tarball:2.5.1' => 'cd05c9589b9f86ecf044c10a2269822bc9eb001eced2582cfffd658b0a50c243',
    'tarball:2.4.3' => '51203d99ed573fa7344bf07ca626f10c7cc094e0846ac4aa0023bd0c83c25a41',
    'tarball:2.0.3' => 'cabdf3c474529854f7ccce8573c5ac68ad34a7e621037535cbc3981f6b23836c',
    'tarball:1.9.5' => '1ac1656debb27497563036f7bffc281490f83f9b8457c0d60bcfb638fb6b6171';
#
add_versions "git:$_" => "pkgconf-$_" for qw[2.5.1 2.4.3 2.0.3 1.9.5];
#
add_tool_deps 'meson', 'ninja', when => sub ($ctx) { $ctx->host_abi->is_windows };
#
on_install sub ($ctx) {
    if ( $ctx->is_windows ) {
        $ctx->add_env( 'PATH', 'bin' );
        $ctx->meson_install( ['-Dtests=disabled'] );
        my $bindir    = File::Spec->catdir( $ctx->stage_dir, 'bin' );
        my $pkgconf   = File::Spec->catfile( $bindir, 'pkgconf.exe' );
        my $pkgconfig = File::Spec->catfile( $bindir, 'pkg-config.exe' );
        die "Expected '$pkgconf' after pkgconf build\n" unless -f $pkgconf;
        File::Copy::copy( $pkgconf, $pkgconfig ) or die "Failed to copy '$pkgconf' to '$pkgconfig': $!\n";
        return;
    }
    $ctx->autotools_install( [], in_source => true );
};
#
on_test sub ($ctx) {
    my $exe_ext = $ctx->is_windows ? '.exe' : '';
    my $exe     = File::Spec->catfile( $ctx->stage_dir, 'bin', "pkgconf$exe_ext" );
    die "Missing built pkgconf binary at '$exe'\n" unless -f $exe;
    $ctx->run( $exe, '--version' );
    if ( $ctx->is_windows ) {
        my $pc = File::Spec->catfile( $ctx->stage_dir, 'bin', "pkg-config$exe_ext" );
        die "Missing pkg-config symlink/copy at '$pc'\n" unless -f $pc;
        $ctx->run( $pc, '--version' );
    }
};
