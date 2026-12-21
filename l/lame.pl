use v5.40;
use lib '..\..\..\Merge\Xeno.pm\lib', '/mnt/e/Merge/Xeno.pm/lib';
use xenofile;
use File::Basename qw[basename];
use File::Copy     qw[copy];
use File::Glob     qw[bsd_glob];
use File::Path     qw[make_path];
use File::Spec;
use Xeno::Tool::Make;
#
name 'lame';
homepage 'https://lame.sourceforge.io/';
description 'High quality MPEG Audio Layer III (MP3) encoder';
license 'LGPL-2.0-or-later';
#
add_urls 'https://downloads.sourceforge.net/project/lame/lame/$(version)/lame-$(version).tar.gz';
add_version '3.100' => 'ddfe36cab873794038ae2c1210557ad34857a4b6bdc515785d1da9e175b1da1e';
#
add_tool_deps 'nasm', when => sub ($ctx) { $ctx->is_arch( 'x86', 'x64' ) };
#
# @see https://github.com/xmake-io/xmake-repo/pull/8377#issuecomment-3405442429
# Note: Xeno normalizes arm* to a32/a64 (mips isn't in Xeno::ABI yet).
on_load sub ($ctx) {
    if ( $ctx->is_linux && $ctx->is_arch( 'a32', 'a64' ) && $ctx->is_debug ) {
        $ctx->config_set( debug => false );
    }
};
on_install sub ($ctx) {
    if ( $ctx->is_msvc ) {

        # Adjustments matching conan-center-index's libmp3lame recipe
        my $mk_file = File::Spec->catfile( $ctx->src_dir, 'Makefile.MSVC' );

        # Honor vc runtime and do not hardcode LTO
        $ctx->replace_in_file( $mk_file, 'CC_OPTS = $(CC_OPTS) /MT',       '', plain => true );
        $ctx->replace_in_file( $mk_file, ' /GL',                           '', plain => true );
        $ctx->replace_in_file( $mk_file, ' /LTCG',                         '', plain => true );
        $ctx->replace_in_file( $mk_file, 'ADDL_OBJ = bufferoverflowU.lib', '', plain => true );

        # Per lame install guide: copy configMS.h -> config.h
        copy( File::Spec->catfile( $ctx->src_dir, 'configMS.h' ), File::Spec->catfile( $ctx->src_dir, 'config.h' ) ) or
            die "Failed to copy configMS.h to config.h: $!\n";
        #
        $ctx->replace_in_file( $mk_file, 'nasmw', 'nasm', plain => true );
        #
        my @configs = ('comp=msvc');
        if ( $ctx->is_arch('x86') ) {
            push @configs, 'asm=yes';
        }
        elsif ( $ctx->is_arch('x64') ) {
            $ctx->replace_in_file( $mk_file, 'MACHINE = /machine:I386', 'MACHINE =/machine:X64', plain => true );
            push @configs, 'MSVCVER=Win64', 'asm=yes';
        }
        elsif ( $ctx->is_arch('a64') ) {
            $ctx->replace_in_file( $mk_file, 'MACHINE = /machine:I386', 'MACHINE =/machine:ARM64', plain => true );
            push @configs, 'MSVCVER=Win64';
        }
        else {
            push @configs, 'asm=yes';
        }
        #
        my $msvc_ctx = $ctx->_with_msvc_env();
        Xeno::Tool::Make->new->build( $msvc_ctx, \@configs, makefile => 'Makefile.MSVC' );
        #
        my $lib_dir = File::Spec->catdir( $ctx->stage_dir, 'lib' );
        my $bin_dir = File::Spec->catdir( $ctx->stage_dir, 'bin' );
        my $inc_dir = File::Spec->catdir( $ctx->stage_dir, 'include', 'lame' );
        make_path( $lib_dir, $bin_dir, $inc_dir );
        #
        for my $src ( bsd_glob( File::Spec->catfile( $ctx->src_dir, 'output', '*.lib' ) ) ) {
            copy( $src, File::Spec->catfile( $lib_dir, basename($src) ) ) or die "Copy failed for '$src': $!\n";
        }
        for my $src ( bsd_glob( File::Spec->catfile( $ctx->src_dir, 'output', '*.exe' ) ) ) {
            copy( $src, File::Spec->catfile( $bin_dir, basename($src) ) ) or die "Copy failed for '$src': $!\n";
        }
        for my $src ( bsd_glob( File::Spec->catfile( $ctx->src_dir, 'include', '*.h' ) ) ) {
            copy( $src, File::Spec->catfile( $inc_dir, basename($src) ) ) or die "Copy failed for '$src': $!\n";
        }
        return;
    }

    # Linux, macOS, BSD (and MinGW Windows)
    # Fix undefined symbol error _lame_init_old:
    # https://sourceforge.net/p/lame/mailman/message/36081038/
    $ctx->replace_in_file( 'include/libmp3lame.sym', "lame_init_old\n", '',         plain => true );
    $ctx->replace_in_file( 'frontend/lametime.c',    '_O_BINARY',       'O_BINARY', plain => true ) if $ctx->is_plat('cygwin');
    my @cfg = ( $ctx->is_arch( 'x86', 'x64' ) ? ('--enable-nasm') : () );
    push @cfg, 'am_cv_func_iconv=no' if $ctx->is_mingw;    # LAME 3.100 bug #487: parse.c needs POSIX langinfo.h when HAVE_ICONV=1
    $ctx->autotools_install( \@cfg );
};
#
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'lame_encode_buffer', includes => 'lame/lame.h' ) or die "lame_encode_buffer link test failed (missing in lame/lame.h)\n";
};
