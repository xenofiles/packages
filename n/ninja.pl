use v5.40;
use lib '..\..\..\Merge\Xeno.pm\lib', '/mnt/e/Merge/Xeno.pm/lib';
use xenofile;
use File::Basename qw[basename];
use File::Copy     qw[copy];
use File::Path     qw[make_path];
use File::Spec;
#
name 'ninja';
kind 'binary';
homepage 'https://ninja-build.org/';
description 'Small build system for use with gyp or CMake.';
license 'Apache-2.0';
#
my $IS_WIN_ARM64 = sub ($ctx) { $ctx->host_abi->is_windows && $ctx->host_abi->is_arch('a64') };
my $IS_WIN_X86   = sub ($ctx) { $ctx->host_abi->is_windows && !$ctx->host_abi->is_arch('a64') };
my $IS_MACOS     = sub ($ctx) { $ctx->host_abi->is_plat('macosx') };
my $IS_UNIX_SRC  = sub ($ctx) { $ctx->host_abi->is_plat(qw[linux bsd]) };
#
my %WIN_ARM64_VERS = (
    'v1.12.1' => '79c96a50e0deafec212cfa85aa57c6b74003f52d9d1673ddcd1eab1c958c5900',
    'v1.13.1' => 'fb959b674970e36a7c9a23191524b80fb5298fc71fc98bfa42456bcc0a8dfb2f',
    'v1.13.2' => 'e52f0bdef9dfb1003229dbd6508a508c4073fd017247002adc66e5e806cb0391'
);
for my $v ( sort keys %WIN_ARM64_VERS ) {
    add_version
        $v => {
        url              => "https://github.com/ninja-build/ninja/releases/download/$v/ninja-winarm64.zip",
        sha256           => $WIN_ARM64_VERS{$v},
        strip_components => 0
        },
        when => $IS_WIN_ARM64;
}
#
my %WIN_X86_VERS = (
    'v1.9.0'  => '2d70010633ddaacc3af4ffbd21e22fae90d158674a09e132e06424ba3ab036e9',
    'v1.10.1' => '5d1211ea003ec9760ad7f5d313ebf0b659d4ffafa221187d2b4444bc03714a33',
    'v1.10.2' => 'bbde850d247d2737c5764c927d1071cbb1f1957dcabda4a130fa8547c12c695f',
    'v1.11.0' => 'd0ee3da143211aa447e750085876c9b9d7bcdd637ab5b2c5b41349c617f22f3b',
    'v1.11.1' => '524b344a1a9a55005eaf868d991e090abce07fa109f1820d40e74642e289abc',
    'v1.12.1' => 'f550fec705b6d6ff58f2db3c374c2277a37691678d6aba463adcbb129108467a',
    'v1.13.1' => '26a40fa8595694dec2fad4911e62d29e10525d2133c9a4230b66397774ae25bf',
    'v1.13.2' => '07fc8261b42b20e71d1720b39068c2e14ffcee6396b76fb7a795fb460b78dc65'
);
for my $v ( sort keys %WIN_X86_VERS ) {
    add_version
        $v =>
        { url => "https://github.com/ninja-build/ninja/releases/download/$v/ninja-win.zip", sha256 => $WIN_X86_VERS{$v}, strip_components => 0 },
        when => $IS_WIN_X86;
}
#
my %MAC_VERS = (
    'v1.9.0'  => '26d32a79f786cca1004750f59e545199bf110e21e300d3c2424c1fddd78f28ab',
    'v1.10.1' => '0bd650190d4405c15894055e349d9b59d5690b0389551d757c5ed2d3841972d1',
    'v1.10.2' => '6fa359f491fac7e5185273c6421a000eea6a2f0febf0ac03ac900bd4d80ed2a5',
    'v1.11.0' => '21915277db59756bfc61f6f281c1f5e3897760b63776fd3d360f77dd7364137f',
    'v1.11.1' => '482ecb23c59ae3d4f158029112de172dd96bb0e97549c4b1ca32d8fad11f873e',
    'v1.12.1' => '89a287444b5b3e98f88a945afa50ce937b8ffd1dcc59c555ad9b1baf855298c9',
    'v1.13.1' => 'da7797794153629aca5570ef7c813342d0be214ba84632af886856e8f0063dd9',
    'v1.13.2' => 'c99048673aa765960a99cf10c6ddb9f1fad506099ff0a0e137ad8960a88f321b'
);
for my $v ( sort keys %MAC_VERS ) {
    add_version
        $v   => { url => "https://github.com/ninja-build/ninja/releases/download/$v/ninja-mac.zip", sha256 => $MAC_VERS{$v}, strip_components => 0 },
        when => $IS_MACOS;
}
#
add_urls 'https://github.com/ninja-build/ninja/archive/refs/tags/$(version).tar.gz', 'https://github.com/ninja-build/ninja.git', when => $IS_UNIX_SRC;
#
add_versions
    'v1.9.0'  => '5d7ec75828f8d3fd1a0c2f31b5b0cea780cdfe1031359228c428c1a48bfcd5b9',
    'v1.10.1' => 'a6b6f7ac360d4aabd54e299cc1d8fa7b234cd81b9401693da21221c62569a23e',
    'v1.10.2' => 'ce35865411f0490368a8fc383f29071de6690cbadc27704734978221f25e2bed',
    'v1.11.0' => '3c6ba2e66400fe3f1ae83deb4b235faf3137ec20bd5b08c29bfc368db143e4c6',
    'v1.11.1' => '31747ae633213f1eda3842686f83c2aa1412e0f5691d1c14dbbcc67fe7400cea',
    'v1.12.1' => '821bdff48a3f683bc4bb3b6f0b5fe7b2d647cf65d52aeb63328c91a6c6df285a',
    'v1.13.1' => 'f0055ad0369bf2e372955ba55128d000cfcc21777057806015b45e4accbebf23',
    'v1.13.2' => '974d6b2f4eeefa25625d34da3cb36bdcebe7fbce40f4c16ac0835fd1c0cbae17',
    when      => $IS_UNIX_SRC;
#
add_tool_deps 'cmake', when => $IS_UNIX_SRC;
#
on_install sub ($ctx) {
    my $bin_dir = File::Spec->catdir( $ctx->stage_dir, 'bin' );
    if ( $ctx->is_plat(qw[windows msys cygwin]) ) {
        make_path($bin_dir);
        my $src = File::Spec->catfile( $ctx->src_dir, 'ninja.exe' );
        my $dst = File::Spec->catfile( $bin_dir,      'ninja.exe' );
        copy( $src, $dst ) or die "Failed to copy '$src' to '$dst': $!\n";
        return;
    }
    if ( $ctx->is_plat('macosx') ) {
        make_path($bin_dir);
        my $src = File::Spec->catfile( $ctx->src_dir, 'ninja' );
        my $dst = File::Spec->catfile( $bin_dir,      'ninja' );
        copy( $src, $dst ) or die "Failed to copy '$src' to '$dst': $!\n";
        chmod 0755, $dst;
        return;
    }

    # Linux, BSD
    if ( -f File::Spec->catfile( $ctx->src_dir, 'CMakeLists.txt' ) ) {
        $ctx->cmake_install( ['-DBUILD_TESTING=OFF'] );
    }
    else {
        # Fallback for v1.9.0 (pre-CMakeLists.txt)
        my $py = $ctx->find_tool('python3') // $ctx->find_tool('python') // 'python3';
        $ctx->run_src( $py, 'configure.py', '--bootstrap' );
        make_path($bin_dir);
        my $dst = File::Spec->catfile( $bin_dir, 'ninja' );
        copy( File::Spec->catfile( $ctx->src_dir, 'ninja' ), $dst ) or die "Copy failed: $!\n";
        chmod 0755, $dst;
    }
};
#
on_test sub ($ctx) {
    $ctx->run( 'ninja', '--version' );
};
