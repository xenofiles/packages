use v5.40;
use File::Spec;
use xenofile;
#
name 'openjdk';
kind 'binary';
homepage 'https://jdk.java.net';
description 'Java Development Kit builds, from Oracle / Microsoft';
license 'GPL-2.0';
#
my %VERS = (
    'windows-x64' => {
        url  => 'https://aka.ms/download-jdk/microsoft-jdk-$(version)-windows-x64.zip',
        vers => {
            '21.0.5'  => '12e42c2c572a111f38e2a9e044afc50dbdac850349a4d4bb26808ed33119a9cd',
            '21.0.10' => '45a44af1f832e720ea6ad90dd7b2c94a48b2e5bf2fab92b2403e975f78d7d5e1',
            '25.0.2'  => '38d1a42d189c50b24152014ef131931f25f4cc80400ce618f0477f5e4e5aa252'
        },
        when => sub ($ctx) { $ctx->host_abi->is_windows && $ctx->host_abi->is_arch('x64') }
    },
    'windows-a64' => {
        url  => 'https://aka.ms/download-jdk/microsoft-jdk-$(version)-windows-aarch64.zip',
        vers => {
            '21.0.5'  => '5eaa375659c543a5d3310d51004e3bdc290ff9e48e9bcd29187dfafeca97c2a4',
            '21.0.10' => '924c7127929aeb90019c1982a26b0a88337aed00ef333afb0bec28c06a6b5767',
            '25.0.2'  => 'e0d9380cf3d0b5efc675664fa0db22cc9eb5d77c4fd2a132f4b58df0608593cf'
        },
        when => sub ($ctx) { $ctx->host_abi->is_windows && $ctx->host_abi->is_arch('a64') }
    },
    'linux-x64' => {
        url  => 'https://aka.ms/download-jdk/microsoft-jdk-$(version)-linux-x64.tar.gz',
        vers => {
            '21.0.5'  => '0d42a80dbc92f2f112e6db3b4b9bd278c0776a73b6050812e720230813487ebd',
            '21.0.10' => '18ca81d9cbca9b34eb3976c515310dc025efeb23c90616e3faa61c275acf60fd',
            '25.0.2'  => '3ed688a48c9b9295e67f074a5d201f761af15f83a2e003e5d8fd6dd93c18a10a'
        },
        when => sub ($ctx) { $ctx->host_abi->os eq 'linux' && $ctx->host_abi->is_arch('x64') }
    },
    'linux-a64' => {
        url  => 'https://aka.ms/download-jdk/microsoft-jdk-$(version)-linux-aarch64.tar.gz',
        vers => {
            '21.0.5'  => '356844fe544085b00cd73935e0c7a4c534f286799728fa6d6e996d1cb8b1a682',
            '21.0.10' => '5d80661f5a55c6d0f3abba2b8196b269fa6a490142f4c751c8373058c00ba233',
            '25.0.2'  => 'bdc5fffc0d1e741ab7840b8e733fca48b70d1b6838db4d90b94a78b90e6ea8cb'
        },
        when => sub ($ctx) { $ctx->host_abi->os eq 'linux' && $ctx->host_abi->is_arch('a64') }
    },
    'macosx-x64' => {
        url  => 'https://aka.ms/download-jdk/microsoft-jdk-$(version)-macos-x64.tar.gz',
        vers => {
            '21.0.5'  => '3e2317348141b28203fac39eaa60c14a1b3f1fdb9cfdbcb793eaa4dd5828da6e',
            '21.0.10' => 'b4c94a74d06e1046480ebe35e01e038b532e966b10ff797dc8d530ee75fa560e',
            '25.0.2'  => '6bc02fd3182dee12510f253d08eeac342a1f0e03d7f4114763f83d8722e2915e'
        },
        when => sub ($ctx) { $ctx->host_abi->os eq 'macosx' && $ctx->host_abi->is_arch('x64') }
    },
    'macosx-a64' => {
        url  => 'https://aka.ms/download-jdk/microsoft-jdk-$(version)-macos-aarch64.tar.gz',
        vers => {
            '21.0.5'  => '78aa915475b426c03059cc51e9c12596a5138457bd7ebb9b90daad119551662d',
            '21.0.10' => 'f480c5533d37564640fb831c6c1f3c674889bc5ffd363bb7019c69ea9335cf23',
            '25.0.2'  => '0bface8af5ceea3bf8b7eec6d38f1a68b68b60db5ea14eb2a1bd9767cf971fed'
        },
        when => sub ($ctx) { $ctx->host_abi->os eq 'macosx' && $ctx->host_abi->is_arch('a64') }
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
add_configs shared   => { type => 'bool',   default => true,  readonly => true, description => 'Download shared binaries.' };
add_configs debug    => { type => 'bool',   default => false, readonly => true, description => 'Enable debug symbols.' };
add_configs runtimes => { type => 'string', default => 'MD', readonly => true, description => 'Set compiler runtimes.' };
#
add_extsources 'pacman::jdk-openjdk', 'apt::default-jdk', when => { plat => 'linux' };
add_extsources 'brew::openjdk', when => { plat => 'macosx' };
#
on_check sub ($ctx) {
    die "openjdk is unsupported on " . $ctx->plat . "\n" unless $ctx->is_plat(qw[windows msys linux macosx]);
    die "openjdk is unsupported on 32-bit arch\n"        unless $ctx->is_arch(qw[x64 a64]);
};
#
on_fetch sub ( $ctx, $opt ) {
    my $java = $ctx->find_tool('java');
    if ( !defined $java && $ctx->is_linux ) {
        for my $v (qw[25 21 17 11 8]) {
            my $cand = "/usr/lib/jvm/java-$v-openjdk-amd64/bin/java";
            if ( -x $cand ) { $java = $cand; last; }
        }
    }
    return undef unless defined $java;
    my ( $out, $rc ) = Xeno::Util::capture_cmd( $java, '-version' );
    my ($ver) = ( $out // '' ) =~ /version\s+"(\d+(?:\.\d+)*)"/;
    return undef unless defined $ver;
    return { version => $ver, bin_dirs => [ File::Basename::dirname($java) ] };
};
#
on_load sub ($ctx) {
    if ( $ctx->is_linux ) {
        $ctx->add_requires( 'alsa-lib', opts => { shared => true, versioned => false } );
        $ctx->add_requires(qw[freetype libxtst libxi libxrender]);
    }
};
#
on_install sub ($ctx) {
    my $root = $ctx->is_apple ? File::Spec->catdir( $ctx->src_dir, 'Contents', 'Home' ) : $ctx->src_dir;
    $root = $ctx->src_dir unless -d $root;
    for my $sub (qw[bin include lib conf]) {
        my $s = File::Spec->catdir( $root, $sub );
        Xeno::Util::copy_tree( $s, File::Spec->catdir( $ctx->stage_dir, $sub ) ) if -d $s;
    }
    my $jmods = File::Spec->catdir( $root, 'jmods' );
    Xeno::Util::copy_tree( $jmods, File::Spec->catdir( $ctx->stage_dir, 'lib', 'jmods' ) ) if -d $jmods;
    my $plat = $ctx->is_windows ? 'win32' : $ctx->is_apple ? 'darwin' : 'linux';
    $ctx->add_include_dirs( File::Spec->catdir( $ctx->stage_dir, 'include' ), File::Spec->catdir( $ctx->stage_dir, 'include', $plat ) );
    $ctx->add_bin_dirs( File::Spec->catdir( $ctx->stage_dir, 'bin' ) );
    $ctx->add_bin_dirs( File::Spec->catdir( $ctx->stage_dir, 'bin', 'server' ) ) if $ctx->is_windows;
};
#
on_test sub ($ctx) {
    $ctx->run( 'java', '-version' ) unless $ctx->is_cross;
};
