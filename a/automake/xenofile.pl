use xenofile;
use File::Spec;
#
name 'automake';
kind 'binary';
homepage 'https://www.gnu.org/software/automake/';
description 'A tool for automatically generating Makefile.in files compliant with the GNU Coding Standards.';
license 'GPL-2.0-or-later';
#
add_urls 'https://ftpmirror.gnu.org/gnu/automake/automake-$(version).tar.gz', 'https://ftp.gnu.org/gnu/automake/automake-$(version).tar.gz',
    'https://mirrors.ustc.edu.cn/gnu/automake/automake-$(version).tar.gz';
#
add_versions
    '1.17'   => '397767d4db3018dd4440825b60c64258b636eaf6bf99ac8b0897f06c89310acd',
    '1.16.5' => '07bd24ad08a64bc17250ce09ec56e921d6343903943e99ccf63bbf0705e34605',
    '1.16.4' => '8a0f0be7aaae2efa3a68482af28e5872d8830b9813a6a932a2571eac63ca1794',
    '1.16.1' => '608a97523f97db32f1f5d5615c98ca69326ced2054c9f82e65bade7fc4c9dea8',
    '1.15.1' => '988e32527abe052307d21c8ca000aa238b914df363a617e38f4fb89f5abf6260',
    '1.9.6'  => 'e6d3030dd3f7a07ee2075da5f77864a3cc3e78c5bf76bb48df23dbe3d6ba13b9',
    '1.9.5'  => '68712753fcb756f3707b7da554917afb348450eb8530cae3b623a067078596fd';
#
add_extsources 'apt::automake', 'pacman::automake', when => { host => 'linux' };
add_tool_deps 'autoconf', 'm4';
#
on_check sub ($ctx) {
    die "automake only supports macosx, linux, or bsd\n" unless $ctx->is_plat(qw[macosx linux bsd]);
};
on_install sub ($ctx) {
    $ctx->autotools_install( in_source => true );
    Xeno::Util::write_text( File::Spec->catfile( $ctx->stage_dir, 'share', 'aclocal', 'dirlist' ), "/usr/local/share/aclocal\n/usr/share/aclocal\n" );
};
on_test sub ($ctx) {
    $ctx->run( 'automake', '--version' );
};
