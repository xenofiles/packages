use xenofile;
#
name 'thrift';
homepage 'https://thrift.apache.org/';
description 'Thrift is a lightweight, language-independent software stack for point-to-point RPC implementation.';
license 'Apache-2.0';
#
add_urls 'https://github.com/apache/thrift/archive/refs/tags/$(version).tar.gz', alias => 'archive';
add_urls 'https://github.com/apache/thrift.git',                                 alias => 'github';
#
add_versions
    'archive:v0.25.0' => 'f6aa5fadd01320e17c73e0c1f3b22c858bd235fe5214a5dd9cd5c830822c4529',
    'archive:v0.24.0' => 'd3a60676b1df3fb9850f6ce1e8a3df9a0efac036ceb4bce8ce46ee3eca735d2d',
    'archive:v0.23.0' => '087ba9517063c8252e9e7fb4e3891a9fd85e20af80e0309e2276eff16791d75c',
    'archive:v0.22.0' => 'c4649c5879dd56c88f1e7a1c03e0fbfcc3b2a2872fb81616bffba5aa8a225a37',
    'archive:v0.21.0' => '31e46de96a7b36b8b8a457cecd2ee8266f81a83f8e238a9d324d8c6f42a717bc',
    'archive:v0.20.0' => 'cd7b829d3d9d87f9f7d708e004eef7629789591ee1d416f4741913bc33e5c27d',
    'archive:v0.19.0' => '6428911db505702c51f7d993155a4a4c8afee83fdd021b52f2eccd8d34780629',
    'archive:v0.18.1' => '9cea30b9700153329ae1926cc05a20bbe3e8451ae270b0c8c5c5fe9929924cb3',
    'archive:v0.18.0' => 'b42a659ebe3711a78de4b14a117ea44558106223593c3f09c0d8dbe8a1b26848',
    'archive:v0.17.0' => 'f5888bcd3b8de40c2c2ab86896867ad9b18510deb412cba3e5da76fb4c604c29',
    'archive:v0.16.0' => 'df2931de646a366c2e5962af679018bca2395d586e00ba82d09c0379f14f8e7b';
#
add_patches '>=0.24.0',          'patches/0.24.0/cmake.patch', '576c09a2d6a5bec3f04f419c8de8fccac7cc7e2c7d3917075a0aa415176aa706';
add_patches '>=0.21.0 <0.24.0',  'patches/0.21.0/cmake.patch', '506f7f70d76e092a62e87ada5290410a203241a08ba362eb82afa6200fae0881';
add_patches '>=0.16.0 <=0.20.0', 'patches/0.16.0/cmake.patch', '8dd82f54d52a37487e64aa3529f4dbcedcda671ab46fcb7a8c0f2c521ee0be9b';
#
my @CONFIGDEPS = qw[glib libevent openssl zlib qt5];
add_configs 'compiler', description => 'Build compiler', default => false, type => 'bool';
for my $dep (@CONFIGDEPS) {
    add_configs $dep, description => "Enable $dep support.", default => false, type => 'bool';
}
#
add_tool_deps 'cmake', 'flex', 'bison';
add_deps 'boost', configs => { locale => true, icu => true };
#
on_check sub ($ctx) {
    die "thrift only supports windows, linux, macosx, or cross targets\n" unless $ctx->is_plat(qw[windows linux macosx]) || $ctx->is_cross;
};
#
on_load sub ($ctx) {
    for my $dep (@CONFIGDEPS) {
        next unless $ctx->option($dep);
        if ( $dep eq 'libevent' && $ctx->option('openssl') ) {
            $ctx->add_requires( 'libevent', configs => { openssl => true } );
        }
        elsif ( $dep eq 'openssl' ) {
            $ctx->add_requires('openssl3');
        }
        elsif ( $dep eq 'qt5' ) {
            $ctx->add_requires( 'qt5core', 'qt5network' );
        }
        else {
            $ctx->add_requires($dep);
        }
    }
};
#
on_install sub ($ctx) {
    my @configs = (
        '-DBUILD_TESTING=OFF',    '-DBUILD_TUTORIALS=OFF', '-DBUILD_CPP=ON', '-DBUILD_JAVA=OFF',
        '-DBUILD_JAVASCRIPT=OFF', '-DBUILD_NODEJS=OFF',    '-DBUILD_PYTHON=OFF'
    );
    for my $dep (@CONFIGDEPS) {
        my $feat = $dep eq 'glib' ? 'C_GLIB' : uc($dep);
        push @configs, "-DWITH_$feat=" . ( $ctx->option($dep) ? 'ON' : 'OFF' );
    }
    push @configs, '-DCMAKE_BUILD_TYPE=' .  ( $ctx->is_debug           ? 'Debug' : 'Release' );
    push @configs, '-DBUILD_SHARED_LIBS=' . ( $ctx->is_shared          ? 'ON'    : 'OFF' );
    push @configs, '-DBUILD_COMPILER=' .    ( $ctx->option('compiler') ? 'ON'    : 'OFF' );
    if ( $ctx->is_windows ) {
        my $rt = $ctx->option('vs_runtime') // $ctx->option('runtimes') // '';
        push @configs, '-DWITH_MT=' . ( $rt =~ /\AMT/i ? 'ON' : 'OFF' );
    }
    $ctx->cmake_install( \@configs );
};
#
on_test sub ($ctx) {
    die "thrift C++ snippet test failed\n"
        unless $ctx->check_cxxsnippets(
        <<~'CPP', includes => 'thrift/transport/TSocket.h', cxxflags => '-std=c++11'
        apache::thrift::transport::TTransport* test() {
            return new apache::thrift::transport::TSocket("localhost", 9090);
        }
        CPP
        );
};
