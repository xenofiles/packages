use xenofile;
use File::Glob qw[bsd_glob];
use File::Spec ();
#
name 'm4';
kind 'binary';
homepage 'https://www.gnu.org/software/m4';
description 'Macro processing language';
#
add_urls 'https://ftpmirror.gnu.org/m4/m4-$(version).tar.xz', 'https://ftp.gnu.org/gnu/m4/m4-$(version).tar.xz',
    'https://mirrors.ustc.edu.cn/gnu/m4/m4-$(version).tar.xz';
#
add_versions
    '1.4.18' => 'f2c1e86ca0a404ff281631bdc8377638992744b175afb806e25871a24a934e07',
    '1.4.19' => '63aede5c6d33b6d9b13511cd0be2cac046f2e70fd0a07aa9573a04a82783af96',
    '1.4.21' => 'f25c6ab51548a73a75558742fb031e0625d6485fe5f9155949d6486a2408ab66';
#
add_patches '1.4.18', 'patches/1.4.18/secure_snprintf.patch',
    sha256 => 'c0a408fbffb7255fcc75e26bd8edab116fc81d216bfd18b473668b7739a4158e',
    when   => { host => 'macosx' };
#
add_extsources 'apt::m4', 'pacman::m4', when => { host => 'linux' };
#
on_check sub ($ctx) {
    die "m4 only supports macosx, linux, msys, cygwin, or bsd\n" unless $ctx->is_plat(qw[macosx linux msys cygwin bsd]);
    # GNU m4's autotools build is not supported for native Windows toolchains; use msys/cygwin.
    die "m4 is unsupported on native Windows (use msys/cygwin)\n" if $ctx->abi->os eq 'windows';
};
on_install sub ($ctx) {

    # Bypass "select" function check
    Xeno::Util::write_text( File::Spec->catfile( $ctx->src_dir, 'tests', 'select.c' ), "int main(int argc, char **argv) { return 0; }\n" );
    #
    # Prevent autotools regeneration on minimal/clock-skewed builders (no autoheader/autoreconf).
    my $now = time;
    for my $f (
        bsd_glob( File::Spec->catfile( $ctx->src_dir, 'aclocal.m4' ) ),
        bsd_glob( File::Spec->catfile( $ctx->src_dir, 'configure' ) ),
        bsd_glob( File::Spec->catfile( $ctx->src_dir, 'config.hin' ) ),
        bsd_glob( File::Spec->catfile( $ctx->src_dir, 'lib', 'config.hin' ) ),
        bsd_glob( File::Spec->catfile( $ctx->src_dir, 'Makefile.in' ) ),
        bsd_glob( File::Spec->catfile( $ctx->src_dir, '*', 'Makefile.in' ) ),
        bsd_glob( File::Spec->catfile( $ctx->src_dir, '*', '*', 'Makefile.in' ) ),
        bsd_glob( File::Spec->catfile( $ctx->src_dir, 'doc', '*.info*' ) ),
        bsd_glob( File::Spec->catfile( $ctx->src_dir, 'doc', '*.1' ) ),
        bsd_glob( File::Spec->catfile( $ctx->src_dir, 'doc', 'stamp-vti' ) ),
    ) {
        utime $now, $now, $f if -f $f;
    }
    $ctx->set_env( AUTOHEADER => 'true' );
    $ctx->set_env( AUTORECONF => 'true' );
    $ctx->set_env( AUTOMAKE   => 'true' );
    $ctx->set_env( ACLOCAL    => 'true' );
    #
    if ( $ctx->is_linux ) {

        # Fix gnulib freadahead.c on newer glibc
        for my $f ( bsd_glob( File::Spec->catfile( $ctx->src_dir, 'lib', '*.c' ) ) ) {
            $ctx->replace_in_file( $f, 'defined _IO_ftrylockfile', 'defined _IO_EOF_SEEN || defined _IO_ftrylockfile', plain => true );
        }
        my $impl = File::Spec->catfile( $ctx->src_dir, 'lib', 'stdio-impl.h' );
        if ( -f $impl ) {
            my $txt = Xeno::Util::read_text($impl);
            $txt .= <<~'C';

                #if defined _IO_EOF_SEEN
                # if !defined _IO_UNBUFFERED
                #  define _IO_UNBUFFERED 0x2
                # endif
                # if !defined _IO_IN_BACKUP
                #  define _IO_IN_BACKUP 0x100
                # endif
                #endif
                C
            Xeno::Util::write_text( $impl, $txt );
        }
    }
    #
    $ctx->autotools_install( ['--disable-dependency-tracking'], cflags => ['-std=gnu99'] );
};
on_test sub ($ctx) {
    $ctx->run( 'm4', '--version' );
};
