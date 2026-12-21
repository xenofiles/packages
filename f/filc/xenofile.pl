use xenofile;
use File::Spec ();
#
name 'filc';
kind 'toolchain';
homepage 'https://fil-c.org/';
description 'A memory safe implementation of the C and C++ programming languages.';
license 'LLVM';
#
my $IS_LINUX_X64 = sub ($ctx) { $ctx->host_abi->is_plat('linux') && $ctx->host_abi->is_arch('x64') };
#
add_urls 'https://github.com/pizlonator/fil-c/releases/download/v$(version)/filc-$(version)-linux-x86_64.tar.xz', when => $IS_LINUX_X64;
#
add_versions
    '0.674' => 'a8ec349f383a49dacc09a9540643164c67081245e591c1e6823609653f2c9740',
    '0.678' => '8c515f704b3ba524566847d78a8c324708a64d0eefadabb40094bc5130aa8995',
    when    => $IS_LINUX_X64;
#
add_tool_deps 'patchelf';
#
on_check sub ($ctx) {
    die "filc only supports linux x64\n" unless $ctx->is_linux && $ctx->is_arch('x64');
};
on_load sub ($ctx) {
    $ctx->add_env( PATH => 'build/bin' );
};
on_install sub ($ctx) {
    my $stage = $ctx->stage_dir;
    Xeno::Util::copy_tree( $ctx->src_dir, $stage );
    #
    my $patchelf = $ctx->tool_bin('patchelf') // 'patchelf';
    my $pathx    = File::Spec->catdir( $stage, 'pizfix', 'lib64' ) . ':' . File::Spec->catdir( $stage, 'pizfix', 'lib' );
    for my $so (
        qw[
        pizfix/lib/libc.so
        pizfix/lib/libpizlo.so
        pizfix/lib/libc++.so.1.0
        pizfix/lib/libc++abi.so.1.0
        pizfix/lib_test/libpizlo.so
        pizfix/lib_test_gcverify/libpizlo.so
        pizfix/lib_gcverify/libpizlo.so
        ]
    ) {
        $ctx->run_in( $stage, $patchelf, '--set-rpath', $pathx, $so );
    }
    #
    my $dest = File::Spec->catdir( $stage, 'pizfix', 'os-include' );
    Xeno::Util::ensure_dir($dest);
    my %links = (
        '/usr/include/linux' => File::Spec->catfile( $dest, 'linux' ),
        ( -e '/usr/include/x86_64-linux-gnu/asm' ? '/usr/include/x86_64-linux-gnu/asm' : '/usr/include/asm' ) => File::Spec->catfile( $dest, 'asm' ),
        '/usr/include/asm-generic' => File::Spec->catfile( $dest, 'asm-generic' )
    );
    for my ( $target, $link )(%links) {
        unlink $link if -l $link || -e $link;
        symlink $target, $link or die "Failed to symlink '$link' -> '$target': $!\n";
    }
    $ctx->add_bin_dirs( File::Spec->catdir( $stage, 'build', 'bin' ) );
};
on_test sub ($ctx) {
    $ctx->run( 'filcc', '--version' );
};
