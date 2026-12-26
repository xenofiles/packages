use v5.40;
use File::Basename qw[dirname];
use xenofile;
#
name 'ifort';
kind 'toolchain';
homepage 'https://www.intel.com/content/www/us/en/developer/tools/oneapi/fortran-compiler.html';
description 'The Fortran Compiler provided by Intel';
#
add_extsources 'apt::intel-oneapi-compiler-fortran', when => { plat => 'linux' };
#
on_fetch sub ( $ctx, $opt ) {
    my $bin = $ctx->find_tool('ifort') // $ctx->find_tool('ifx');
    if ( !defined $bin ) {
        my @cands = glob('/opt/intel/oneapi/compiler/*/bin/ifort'), glob('/opt/intel/oneapi/compiler/*/bin/ifx'),
            glob('/opt/intel/oneapi/compiler/*/linux/bin/intel64/ifort');
        ($bin) = grep { -x $_ } reverse sort @cands;
    }
    return undef unless defined $bin;
    my ( $out, $rc ) = Xeno::Util::capture_cmd( $bin, '--version' );
    my ($ver) = ( $out // '' ) =~ /(\d+\.\d+\.\d+)/;
    return { version => $ver // '2023.1.0', bin_dirs => [ dirname($bin) ] };
};
#
on_check sub ($ctx) {
    die "ifort legacy offline installers were retired by Intel; install Intel oneAPI Fortran on the host\n";
};
#
on_test sub ($ctx) {
    my $bin = $ctx->find_tool('ifort') // $ctx->find_tool('ifx') // 'ifort';
    $ctx->run( $bin, '--version' );
};
