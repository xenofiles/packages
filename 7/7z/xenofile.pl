use v5.40;
use File::Copy qw[copy];
use File::Path qw[make_path];
use File::Spec ();
use xenofile;
use Xeno::Util ();
name '7z';
kind 'binary';
homepage 'https://www.7-zip.org/';
description 'A file archiver with a high compression ratio.';
license 'LGPL-2.1-or-later';
add_urls( archive => 'https://github.com/xmake-mirror/7zip/releases/download/$(version)/7z$(version)-x64.zip' );
add_version '19.00' => sub ($ctx) {
    if ( $ctx->is_windows ) {
        my $suf = $ctx->is_arch(qw[a64 arm64]) ? 'arm64' : $ctx->is_arch(qw[x64 x86_64]) ? 'x64' : 'x86';
        my %sha = (
            x64   => 'fc21cf510d70a69bfa8e5b0449fe0a054fb76e2f8bd568364821f319c8b1d86d',
            x86   => 'f84fab081a2d8a6b5868a2eaf01cd56017363fb24560259cea80567f8062334f',
            arm64 => undef
        );
        return unless exists $sha{$suf} && defined $sha{$suf};
        return {
            url              => "https://github.com/xmake-mirror/7zip/releases/download/19.00/7z19.00-$suf.zip",
            sha256           => $sha{$suf},
            strip_components => 0,
            driver           => 'archive'
        };
    }
    return { git_url => 'https://github.com/xmake-mirror/7zip.git', ref => '21.02', driver => 'custom' };
};
on_install sub ($ctx) {
    my $bin = File::Spec->catdir( $ctx->stage_dir, 'bin' );
    make_path($bin);
    #
    if ( $ctx->is_windows ) {
        Xeno::Util::copy_tree( $ctx->src_dir, $bin );
        return;
    }
    #
    my $makefile = File::Spec->catfile( $ctx->src_dir, 'CPP', '7zip', '7zip_gcc.mak' );
    if ( -f $makefile ) {
        my $txt = Xeno::Util::read_bytes($makefile);
        $txt =~ s/CFLAGS_WARN_WALL = -Wall -Werror -Wextra/CFLAGS_WARN_WALL = -Wall -Wextra/g;
        $txt =~ s/-s\b//g if $ctx->is_apple;                                                     # avoid obsolete ld -s warning on macOS
        Xeno::Util::write_bytes( $makefile, $txt );
    }
    #
    my $alone2 = File::Spec->catdir( $ctx->src_dir, 'CPP', '7zip', 'Bundles', 'Alone2' );
    $ctx->run_in( $alone2, 'make', '-j' . $ctx->jobs, '-f', 'makefile.gcc' );
    #
    my $zz  = File::Spec->catfile( $alone2, '_o', '7zz' );
    my $dst = File::Spec->catfile( $bin,    '7zz' );
    die "Expected built binary '$zz' not found\n" unless -f $zz;
    #
    if ( $ctx->is_posix ) {
        $ctx->run_in( $bin, 'install', '-m', '0755', $zz, $dst );
    }
    else {
        copy( $zz, $dst )        or die "copy '$zz' -> '$dst' failed: $!\n";
        chmod( 0755, $dst ) == 1 or die "chmod 0755 '$dst' failed: $!\n";
    }
    $ctx->run_in( $bin, 'ln', '-sf', '7zz', '7z' );
};
on_test sub ($ctx) {
    my $bin = File::Spec->catdir( $ctx->stage_dir, 'bin' );
    my $exe = File::Spec->catfile( $bin, $ctx->is_windows ? '7z.exe' : '7z' );
    die "Missing staged executable '$exe'\n" unless -e $exe;
    if ( !$ctx->is_windows && !-x $exe ) {
        my $mode = sprintf( '%04o', ( stat($exe) )[2] & 07777 );
        die "Staged executable '$exe' is not executable (mode=$mode)\n";
    }
    $ctx->run( $exe, '--help' );
};
