use File::Copy;
use File::Spec;
use Xeno::Util;
use xenofile;
#
name 'gn';
kind 'binary';
homepage 'https://gn.googlesource.com/gn';
description 'GN is a meta-build system that generates build files for Ninja.';
#
add_urls 'https://github.com/xmake-mirror/gn-releases/releases/download/v$(version)/gn-windows-amd64.zip',
    when => { host => 'windows', host_arch => 'x64' };
add_version
    '20211117' => '517cdbfc1cbcc349d92781cd88ea34fb294b2a7f7b24c10678582eee587ee5b6',
    when       => { host => 'windows', host_arch => 'x64' };
#
add_urls 'https://github.com/xmake-mirror/gn-releases/releases/download/v$(version)/gn-linux-amd64.zip',
    when => { host => 'linux', host_arch => 'x64' };
add_version
    '20211117' => '6cc2da268a8402c0ac4f933fb06e8ac656a2450e5a4b645586b0b6a8b3e2944f',
    when       => { host => 'linux', host_arch => 'x64' };
#
add_urls 'https://github.com/xmake-mirror/gn-releases/releases/download/v$(version)/gn-mac-arm64.zip',
    when => { host => 'macosx', host_arch => 'a64' };
add_version
    '20211117' => '5954adcaaf6ed69ab4c5270897ea389ce94d0584c709040257428f8604400211',
    when       => { host => 'macosx', host_arch => 'a64' };
#
add_urls 'https://github.com/xmake-mirror/gn-releases/releases/download/v$(version)/gn-mac-amd64.zip',
    when => sub ($ctx) { $ctx->host_abi->is_plat('macosx') && !$ctx->host_abi->is_arch('a64') };
add_version
    '20211117' => '025d9d60da03e080603a78c94a885d5c864c859248a877b2684d808aa5987c86',
    when       => sub ($ctx) { $ctx->host_abi->is_plat('macosx') && !$ctx->host_abi->is_arch('a64') };
#
on_check sub ($ctx) {
    die "gn only supports windows, linux, macosx, or msys hosts\n"
        unless $ctx->host_abi->is_plat(qw[windows linux macosx]) || $ctx->is_subhost('msys');
};
#
on_install sub ($ctx) {
    my $bindir = File::Spec->catdir( $ctx->stage_dir, 'bin' );
    Xeno::Util::ensure_dir($bindir);
    opendir my $dh, $ctx->src_dir or die "Cannot read '$ctx->{src_dir}': $!\n";
    for my $f ( readdir $dh ) {
        next unless $f =~ /\Agn/i;
        my $src = File::Spec->catfile( $ctx->src_dir, $f );
        next unless -f $src;
        my $dst = File::Spec->catfile( $bindir, $f );
        File::Copy::copy( $src, $dst ) or die "Failed to copy '$src' to '$dst': $!\n";
        chmod 0755, $dst unless $ctx->is_windows;
    }
    closedir $dh;
    $ctx->add_env( 'PATH', 'bin' );
};
#
on_test sub ($ctx) {
    return if $ctx->is_cross;
    my $exe = File::Spec->catfile( $ctx->stage_dir, 'bin', $ctx->is_windows ? 'gn.exe' : 'gn' );
    die "Missing built gn binary at '$exe'\n" unless -f $exe;
    $ctx->run( $exe, '--version' );
};
