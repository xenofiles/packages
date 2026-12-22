use xenofile;
#
name 'autoconf';
kind 'binary';
homepage 'https://www.gnu.org/software/autoconf/autoconf.html';
description 'An extensible package of M4 macros that produce shell scripts to automatically configure software source code packages.';
license 'GPL-3.0-or-later';
#
add_urls 'http://ftpmirror.gnu.org/gnu/autoconf/autoconf-$(version).tar.gz', 'http://ftp.gnu.org/gnu/autoconf/autoconf-$(version).tar.gz',
    'https://mirrors.ustc.edu.cn/gnu/autoconf/autoconf-$(version).tar.gz', 'git://git.sv.gnu.org/autoconf';
#
add_versions
    '2.68' => 'eff70a2916f2e2b3ed7fe8a2d7e63d72cf3a23684b56456b319c3ebce0705d99',
    '2.69' => '954bd69b391edc12d6a4a51a2dd1476543da5c6bbf05a95b59dc0dd6fd4c2969',
    '2.71' => '431075ad0bf529ef13cb41e9042c542381103e80015686222b8a9d4abef42a1c',
    '2.72' => 'afb181a76e1ee72832f6581c0eddf8df032b83e2e0239ef79ebedc4467d92d6e',
    '2.73' => '259ddfa3bddc799cfb81489cc0f17dfdf1bd6d1505dda53c0f45ff60d6a4f9a7';
#
add_extsources 'apt::autoconf', when => { host => 'linux' };
add_tool_deps 'm4@>=1.4.16';
#
on_check sub ($ctx) {
    die "autoconf only supports macosx, linux, or bsd\n" unless $ctx->is_plat(qw[macosx linux bsd]);
};
on_install sub ($ctx) {
    $ctx->autotools_install;
};
on_test sub ($ctx) {
    $ctx->run( 'autoconf', '--version' );
};
