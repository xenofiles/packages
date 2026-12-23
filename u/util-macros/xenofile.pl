use v5.40;
use xenofile;
#
name 'util-macros';
homepage 'https://www.x.org/';
description 'X.Org: Set of common autoconf macros used by X.Org packages';
license 'MIT';
driver 'autotools';
#
add_urls 'https://xorg.freedesktop.org/archive/individual/util/util-macros-$(version).tar.gz';
add_version '1.20.2' => 'f642f8964d81acdf06653fdf9dbc210c43ce4bd308bd644a8d573148d0ced76b';
#
add_extsources 'pkgconfig::xorg-macros', when => sub ($ctx) { !$ctx->is_windows };
add_extsources 'apt::xutils-dev',        when => { plat => 'linux' };
add_extsources 'brew::util-macros',      when => { plat => 'macosx' };
