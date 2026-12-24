use v5.40;
use File::Spec;
use xenofile;
name 'zig';
kind 'toolchain';
homepage 'https://ziglang.org';
description 'Zig is a general-purpose programming language and toolchain for maintaining robust, optimal, and reusable software.';
license 'MIT';
add_version '0.13.0' => sub ($ctx) {
    my $os   = $ctx->is_windows     ? 'windows' : $ctx->is_plat('macosx') ? 'macos' : 'linux';
    my $arch = $ctx->is_arch('a64') ? 'aarch64' : 'x86_64';
    my $ext  = $ctx->is_windows     ? 'zip'     : 'tar.xz';
    my %sha256 = (
        'macos-x86_64'   => '8b06ed1091b2269b700b3b07f8e3be3b833000841bae5aa6a09b1a8b4773effd',
        'macos-aarch64'  => '46fae219656545dfaf4dce12fb4e8685cec5b51d721beee9389ab4194d43394c',
        'linux-x86_64'   => 'd45312e61ebcc48032b77bc4cf7fd6915c11fa16e4aad116b66c9468211230ea',
        'linux-aarch64'  => '041ac42323837eb5624068acd8b00cd5777dac4cf91179e8dad7a7e90dd0c556',
        'windows-x86_64' => 'd859994725ef9402381e557c60bb57497215682e355204d754ee3df75ee3c158',
        'windows-aarch64'=> '95ff88427af7ba2b4f312f45d2377ce7a033e5e3c620c8caaa396a9aba20efda',
    );
    return {
        url              => "https://ziglang.org/download/0.13.0/zig-$os-$arch-0.13.0.$ext",
        sha256           => $sha256{"$os-$arch"},
        strip_components => 1
    };
};
on_install sub ($ctx) {
    Xeno::Util::copy_tree( $ctx->src_dir, $ctx->stage_dir );
};
on_test sub ($ctx) {
    my $zig = File::Spec->catfile( $ctx->stage_dir, 'zig' . ( $ctx->is_windows ? '.exe' : '' ) );
    $ctx->run( $zig, 'version' );
};
