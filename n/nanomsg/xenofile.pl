use xenofile;
use File::Spec;
#
name 'nanomsg';
homepage 'https://nanomsg.org';
description 'A simple high-performance implementation of several "scalability protocols".';
license 'MIT';
#
add_urls 'https://github.com/nanomsg/nanomsg/archive/refs/tags/$(version).tar.gz', 'https://github.com/nanomsg/nanomsg.git';
#
add_versions
    '1.3.0' => 'acf65c0ef312f431aa3c4cb114326781c999ec0c977067f3a1f0c81b5ec8710f',
    '1.2.5' => 'fd8f3695484c88f45eac83b7c866e5826e894e102b0d4974be08cb47e18d2ab9',
    '1.2.2' => '3ffeafa9335245a23a99827e8d389bfce5100610f44ebbe4bfaf47e8192d5939',
    '1.2.1' => '2e6c20dbfcd4882e133c819ac77501e9b323cb17ae5b3376702c4446261fbc23';
add_configs tools => { type => 'bool', default => false, description => 'Build tools' };
#
add_syslinks qw[ws2_32 mswsock advapi32], when => { plat => [qw(windows mingw)] };
add_syslinks 'pthread',                   when => { plat => [qw(linux bsd)] };
#
add_tool_deps 'cmake';
#
on_load sub ($ctx) {
    if ( ( $ctx->is_windows || $ctx->is_mingw ) && $ctx->is_static ) {
        $ctx->add_defines('NN_STATIC_LIB');
    }
};
on_install sub ($ctx) {
    my @configs = (
        '-DNN_ENABLE_DOC=OFF', '-DNN_TESTS=OFF',
        '-DCMAKE_POLICY_DEFAULT_CMP0057=NEW', '-DNN_STATIC_LIB=' . ( $ctx->is_shared ? 'OFF' : 'ON' ),
        '-DNN_TOOLS=' . ( $ctx->option('tools') ? 'ON' : 'OFF' )
    );
    push @configs, '-DNNG_SANITIZER=address' if $ctx->option('asan');
    #
    my %opt;
    $opt{cxflags} = ['-Wno-error=incompatible-pointer-types'] if !$ctx->is_msvc;
    $ctx->cmake_install( \@configs, %opt );

    # Missing NN_STATIC_LIB in upstream nanomsg.pc
    my $pc = File::Spec->catfile( $ctx->stage_dir, 'lib', 'pkgconfig', 'nanomsg.pc' );
    unlink $pc if -f $pc;
};
#
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'nn_allocmsg', includes => 'nanomsg/nn.h' ) or die "nn_allocmsg link test failed\n";
};
