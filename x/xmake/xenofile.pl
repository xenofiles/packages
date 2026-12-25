use v5.40;
use xenofile;
#
name 'xmake';
kind 'binary';
homepage 'https://xmake.io/';
description 'A cross-platform build utility based on Lua';
license 'Apache-2.0';
#
github 'xmake-io/xmake';
add_urls 'https://github.com/xmake-io/xmake.git';
add_version '2.9.8' => { ref => 'v2.9.8', submodules => true };
add_version '3.0.0' => { ref => 'v3.0.0', submodules => true };
#
add_extsources 'github::xmake-io/xmake', when => { plat => 'windows' };
add_extsources 'brew::xmake',            when => { plat => 'macosx' };
#
on_check sub ($ctx) {
    die "xmake source build requires sh and make\n" if $ctx->is_windows && !$ctx->find_tool('sh');
};
#
on_install sub ($ctx) {
    require Xeno::Tool::Make;
    my $sh = $ctx->find_tool('sh') // '/bin/sh';
    $ctx->run_src( $sh, './configure' );
    my $mk = Xeno::Tool::Make->new;
    $mk->build($ctx);
    $mk->install($ctx);
};
#
on_test sub ($ctx) {
    $ctx->run( 'xmake', '--version' );
};
