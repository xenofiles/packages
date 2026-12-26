use v5.40;
use File::Spec;
use xenofile;
#
name 'libintl';
homepage 'https://www.gnu.org/software/gettext/';
description 'GNU gettext runtime';
license 'LGPL-2.1';
#
add_urls 'https://mirrors.dotsrc.org/gnu/gettext/gettext-$(version).tar.xz', 'https://ftpmirror.gnu.org/gnu/gettext/gettext-$(version).tar.xz',
    'https://ftp.gnu.org/gnu/gettext/gettext-$(version).tar.xz';
#
add_versions
    '0.21'   => 'd20fcbb537e02dcf1383197ba05bd0734ef7bf5db06bdb241eb69b7d16b73192',
    '0.22.3' => 'b838228b3f8823a6c1eddf07297197c4db13f7e1b173b9ef93f3f945a63080b6',
    '1.0'    => '71132a3fb71e68245b8f2ac4e9e97137d3e5c02f415636eb508ae607bc01add7';
#
add_syslinks 'advapi32', when => { plat => [qw(windows mingw)] };
add_syslinks 'pthread',  when => { plat => 'bsd' };
#
on_fetch sub ( $ctx, $opt ) {
    if ( $ctx->is_linux ) {
        return { version => '1.0', include_dirs => ['/usr/include'], libs => [] };
    }
    return undef;
};
#
on_check sub ($ctx) {
    die "libintl source build on Windows/MinGW requires port/CMakeLists.txt\n" if $ctx->is_windows;
};
#
on_install sub ($ctx) {
    if ( $ctx->is_linux ) {
        return;
    }
    my @configs = qw[
        --disable-dependency-tracking
        --disable-silent-rules
        --enable-nls
        --with-included-gettext
        --disable-java
        --disable-csharp
        --disable-c++
        --disable-libasprintf
    ];
    $ctx->autotools_install( \@configs, subdir => 'gettext-runtime' );
};
#
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'ngettext', includes => 'libintl.h' ) or die "ngettext link test failed\n";
};
