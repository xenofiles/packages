use File::Copy;
use File::Spec;
use Xeno::Util;
use xenofile;
#
name 'tinycc';
kind 'toolchain';
homepage 'https://bellard.org/tcc/';
description 'Tiny C Compiler';
#
add_urls 'http://download.savannah.gnu.org/releases/tinycc/tcc-$(version)-win32-bin.zip', when => { host => 'windows', host_arch => 'x86' };
add_version
    '0.9.27' => '02e2bfe8c272a549b15e4bfa4507bd7e05304692af1761db6c1e8e88af675651',
    when     => { host => 'windows', host_arch => 'x86' };
#
add_urls 'http://download.savannah.gnu.org/releases/tinycc/tcc-$(version)-win64-bin.zip',
    when => sub ($ctx) { $ctx->host_abi->is_plat('windows') && !$ctx->host_abi->is_arch('x86') };
add_version
    '0.9.27' => '34a721949a2583fdff725312da092fa0f5f1f284b702e6f811c6954714faabb2',
    when     => sub ($ctx) { $ctx->host_abi->is_plat('windows') && !$ctx->host_abi->is_arch('x86') };
#
add_urls 'http://download.savannah.gnu.org/releases/tinycc/tcc-$(version).tar.bz2', when => sub ($ctx) { !$ctx->host_abi->is_plat('windows') };
add_version
    '0.9.27' => 'de23af78fca90ce32dff2dd45b3432b2334740bb9bb7b05bf60fdbfc396ceb9c',
    when     => sub ($ctx) { !$ctx->host_abi->is_plat('windows') };
#
on_check sub ($ctx) {
    die "tinycc only supports windows, macosx, linux, or bsd\n" unless $ctx->is_plat(qw[windows macosx linux bsd]);
};
#
on_fetch sub ( $ctx, $opt = {} ) {
    return $ctx->find_package( 'system::tcc', kind => 'binary' );
};
#
on_install sub ($ctx) {
    $ctx->add_env( 'PATH', 'bin' );
    if ( $ctx->is_windows ) {
        my $stage  = $ctx->stage_dir;
        my $bindir = File::Spec->catdir( $stage, 'bin' );
        Xeno::Util::ensure_dir($bindir);
        for my $sub (qw[include lib]) {
            my $s = File::Spec->catdir( $ctx->src_dir, $sub );
            Xeno::Util::copy_tree( $s, File::Spec->catdir( $stage, $sub ) ) if -d $s;
        }
        my $libtcc = File::Spec->catdir( $ctx->src_dir, 'libtcc' );
        Xeno::Util::copy_tree( $libtcc, File::Spec->catdir( $bindir, 'libtcc' ) ) if -d $libtcc;
        opendir my $dh, $ctx->src_dir or die "Cannot read '$ctx->{src_dir}': $!\n";
        for my $e ( readdir $dh ) {
            next unless $e =~ /\.(?:exe|dll)\z/i;
            File::Copy::copy( File::Spec->catfile( $ctx->src_dir, $e ), File::Spec->catfile( $bindir, $e ) ) or die "Failed to copy '$e': $!\n";
        }
        closedir $dh;
        return;
    }
    $ctx->autotools_install( [], in_source => true );
};
#
on_test sub ($ctx) {
    $ctx->run( 'tcc', '-v' ) unless $ctx->is_cross;
};
