use v5.40;
use xenofile;
#
name 'ispc';
kind 'toolchain';
homepage 'https://ispc.github.io/';
description 'Intel Implicit SPMD Program Compiler';
license 'BSD-3-Clause';
#
my %VERS = (
    windows => {
        url  => 'https://github.com/ispc/ispc/releases/download/v$(version)/ispc-v$(version)-windows.zip',
        vers => {
            '1.17.0' => 'e9a7cc98f69357482985bcbf69fa006632cee7b3606069b4d5e16dc62092d660',
            '1.25.3' => '3a97e325f236c34a68013bf56fcb4e23c811b404207a60c010dc38fa24e60c55',
            '1.26.0' => 'cffe9904d32260994fa264f8fca60eac7be9f8995c122bacf456a1c66ac72987',
            '1.27.0' => '3cb34c0713e587ef33f0c52578df9e02154a577d053f2ba3326819e2bfc24728',
            '1.28.2' => '25966868d97a6f9bc38501b864883558994189446476584e5e491476d540de17'
        },
        when => sub ($ctx) { $ctx->host_abi->is_windows }
    },
    'macosx-x64' => {
        url  => 'https://github.com/ispc/ispc/releases/download/v$(version)/ispc-v$(version)-macOS.x86_64.tar.gz',
        vers => {
            '1.25.3' => '6f35c5aec01a607c98d5661ef0f9e4d13665011247b17dfbc2f6a326120cb2aa',
            '1.26.0' => '6c171c7aa85f5237a8c72091754a76c8b9d95119ec4c8cfe444c7c9a264eec5f',
            '1.27.0' => 'bcb43ef21a25c3b6e89e71cf7024211c4f53c300ad840d051d9b19920248c94c',
            '1.28.2' => 'c3b613fb0250a4d2f89a08969068a294f5d1271fc8d0bd379529468e45ad49fb'
        },
        when => sub ($ctx) { $ctx->host_abi->os eq 'macosx' && $ctx->host_abi->is_arch('x64') }
    },
    'macosx-a64' => {
        url  => 'https://github.com/ispc/ispc/releases/download/v$(version)/ispc-v$(version)-macOS.arm64.tar.gz',
        vers => {
            '1.25.3' => 'a2bc150402bb9523261063d45a0f0deae50900c62238ae031cf9b9530393a4ac',
            '1.26.0' => '02f29de79643875fa4ba42eb46fc27bf6f36d931c8f11d6e9ae18a013388ab5d',
            '1.27.0' => '7a34c6c6406785748c95ba74e68d76557afd26ee513c327fcacc89eba588e690',
            '1.28.2' => '45b5b16b1c24a65fc704cb8bf3f76f166b1dab733532c9ad60b4a024f9526414'
        },
        when => sub ($ctx) { $ctx->host_abi->os eq 'macosx' && $ctx->host_abi->is_arch('a64') }
    },
    'linux-a64' => {
        url  => 'https://github.com/ispc/ispc/releases/download/v$(version)/ispc-v$(version)-linux.aarch64.tar.gz',
        vers => {
            '1.25.3' => '990c509244f32189c7b6e4ea49793706a62445e727b41f10b0883d98fc66f696',
            '1.26.0' => 'c24347e95f504d44f17395b5e6df591c14c40762ad59e4fa130b9a56f2c85da7',
            '1.27.0' => '76d3ec07d60818065ccf714244a1edfc48b91e7b3341b71b4e6ec3d52a06b984',
            '1.28.2' => 'c42267566b8c17a2a00668e168f56087b41e55cf1cea047dd0631cf512d011f7'
        },
        when => sub ($ctx) { $ctx->host_abi->os eq 'linux' && $ctx->host_abi->is_arch('a64') }
    },
    'linux-x64' => {
        url  => 'https://github.com/ispc/ispc/releases/download/v$(version)/ispc-v$(version)-linux.tar.gz',
        vers => {
            '1.17.0' => '6acc5df75efdce437f79b1b6489be8567c6d009e19dcc4851b9b37012afce1f7',
            '1.25.3' => '4a89260cc1d216881735db4e60be72ca4630b8453f352b159867e215c85e1dbd',
            '1.26.0' => 'a50e1d504a6e9bd719188ee57257d76475c8abee957ff9160307756c2a1bbe17',
            '1.27.0' => 'e9c3c653ff3241fce8e2f5c2f26fc1d8e80b8dd73a135bc59627221c00f4d30a',
            '1.28.2' => '32e611de1252cf1e09a6a13327f5746b8477f99e15ffa4cbd1b422386776688c'
        },
        when => sub ($ctx) { $ctx->host_abi->os eq 'linux' && !$ctx->host_abi->is_arch('a64') }
    }
);
for my $k ( sort keys %VERS ) {
    my $e = $VERS{$k};
    for my $v ( sort keys $e->{vers}->%* ) {
        ( my $url = $e->{url} ) =~ s/\$\(version\)/$v/g;
        add_version
            $v   => { url => $url, sha256 => $e->{vers}{$v}, strip_components => 1 },
            when => $e->{when};
    }
}
#
on_check sub ($ctx) {
    die "ispc is unsupported on " . $ctx->plat . "\n" unless $ctx->is_plat(qw[windows macosx linux msys cygwin]);
};
#
on_install sub ($ctx) {
    Xeno::Util::copy_tree( $ctx->src_dir, $ctx->stage_dir );
};
#
on_test sub ($ctx) {
    $ctx->run( 'ispc', '--version' );
};
