use v5.40;
use File::Basename qw[dirname];
use File::Copy     qw[copy];
use File::Find;
use File::Path qw[make_path];
use File::Spec;
use Xeno::Tool::Python;
use xenofile;
#
name 'aqt';
kind 'binary';
homepage 'https://github.com/miurahr/aqtinstall';
description 'aqt: Another (unofficial) Qt CLI Installer on multi-platforms';
license 'MIT';
#
add_configs shared => { type => 'bool', default => true, readonly => true, description => 'Download shared binaries.' };
add_configs runtimes => { type => 'string', default => 'MD', readonly => true, description => 'Set compiler runtimes.' };
#
my $IS_WIN_X86 = sub ($ctx) { $ctx->host_abi->is_windows     && $ctx->host_abi->is_arch('x86') };
my $IS_WIN_X64 = sub ($ctx) { $ctx->host_abi->is_windows     && $ctx->host_abi->is_arch('x64') };
my $IS_MAC_BIN = sub ($ctx) { $ctx->host_abi->os eq 'macosx' && $ctx->host_abi->is_arch(qw[x64 a64]) };
my $IS_PIP     = sub ($ctx) { !$IS_WIN_X86->($ctx)           && !$IS_WIN_X64->($ctx) && !$IS_MAC_BIN->($ctx) };
#
my %WIN_X86 = (
    '3.3.0'  => '372ed5c099f2e010284e9a69cca0731b7dbf29be41100588685c2cd1f917bc40',
    '3.1.21' => 'b79465e771a78a76a8967c4bc49ac93210e25d6ead58b929a57100b3c6da71df',
    '3.1.17' => 'd3abbd3378907f2e3ebf3af3387590245bb04175e1a720d04463b047732e1cd2',
    '3.1.6'  => '093b536fab2e3726a792cdb60292313c0c8950b8aa9b56ccdeff7adb1146f964',
    '3.0.2'  => 'aac5d8949eed3f231bfc589736afe0f88372dc590182c8b3a2bed7c78952b944',
    '2.0.6'  => 'b980985cfeb1cefef1d2ebab91ae4e648873a27fae8831deff8144661480c56a'
);
my %WIN_X64 = (
    '3.3.0'  => '4f74d4c95c464d238d7e17ec2d9b7f22a7c333f0f5270a62584e2b47fc765150',
    '3.1.21' => 'da834e08268f3ffbb4c3e1c3e8a3ef8885d446e96e48dd35780a8d73e4a9e4ed',
    '3.1.17' => '02acc10c6317a2a9f76464d5c26b129b836531f81938b2b222498c495d69fcdb',
    '3.1.6'  => '4f7e3fbc2d155f903ed9597b7929201681ffb7628e97765511cc7efa8a60f3e6',
    '3.0.2'  => '96e46eca0d18a899db00a26facd20c799f2400645aef6445d49f4bd0aeab0a3f',
    '2.0.6'  => 'b0ad07fe8fd2c094425449f3053598959e467833dadf509da948571259510078'
);
my %MAC_BIN = (
    '3.3.0'  => 'fcc241c15ef6b9880b1ecb1f162fc9eca439f0628ae962eb20ba45dc279abe1a',
    '3.1.21' => 'aa720dbf0928b0843d02b06273086d0e4974b742461783c343b6ddde5ec7e0be',
    '3.1.17' => 'cb51decbc12500d2e3e4b743dd4abb86a91fd9f25a916cafe54572963acf0690'
);
for my $v ( sort keys %WIN_X86 ) {
    add_version
        $v   => { url => "https://github.com/miurahr/aqtinstall/releases/download/v$v/aqt_x86.exe", sha256 => $WIN_X86{$v}, format => 'binary' },
        when => $IS_WIN_X86;
}
for my $v ( sort keys %WIN_X64 ) {
    add_version
        $v   => { url => "https://github.com/miurahr/aqtinstall/releases/download/v$v/aqt_x64.exe", sha256 => $WIN_X64{$v}, format => 'binary' },
        when => $IS_WIN_X64;
}
for my $v ( sort keys %MAC_BIN ) {
    add_version
        $v   => { url => "https://github.com/miurahr/aqtinstall/releases/download/v$v/aqt-macos", sha256 => $MAC_BIN{$v}, format => 'binary' },
        when => $IS_MAC_BIN;
}
for my $v (qw[3.3.0 3.1.21 3.1.17]) {
    add_version $v => {}, when => $IS_PIP;
}
#
on_load sub ($ctx) {
    if ( $IS_PIP->($ctx) ) {
        $ctx->add_requires_tool( '7z', 'xeno::python@^3.6' );
    }
};
#
on_download sub ($ctx) {
    return if $IS_PIP->($ctx);
    my $src  = $ctx->source;
    my $name = $ctx->is_windows ? 'aqt.exe' : 'aqt';
    my $dest = File::Spec->catfile( $ctx->src_dir, $name );
    Xeno::Fetch->new->download( $src->{url}, $dest, sha256 => $src->{sha256} );
};
#
on_install sub ($ctx) {
    my $bin_dir = File::Spec->catdir( $ctx->stage_dir, 'bin' );
    make_path($bin_dir);
    if ( $IS_WIN_X86->($ctx) || $IS_WIN_X64->($ctx) ) {
        copy( File::Spec->catfile( $ctx->src_dir, 'aqt.exe' ), File::Spec->catfile( $bin_dir, 'aqt.exe' ) ) or die $!;
        return;
    }
    if ( $IS_MAC_BIN->($ctx) ) {
        my $dst = File::Spec->catfile( $bin_dir, 'aqt' );
        copy( File::Spec->catfile( $ctx->src_dir, 'aqt' ), $dst ) or die $!;
        chmod 0755, $dst;
        return;
    }
    my $pytool    = Xeno::Tool::Python->new;
    my $py        = $pytool->python_bin($ctx);
    my $is_win_py = $pytool->is_windows_python( $ctx, $py );
    $ctx->mark_as_pathenv('PYTHONPATH');
    $pytool->pip_install( $ctx, $ctx->stage_dir, 'aqtinstall==' . $ctx->version );
    my @sp_dirs;
    File::Find::find(
        {   no_chdir => 1,
            wanted   => sub {
                return unless -f $_ && m{[/\\]aqt[/\\]__init__\.py\z};
                push @sp_dirs, dirname( dirname($_) );
            }
        },
        $ctx->stage_dir
    );
    @sp_dirs = Xeno::Util::dedup_first(@sp_dirs);
    if ($is_win_py) {
        $ctx->set_receipt_env( 'PYTHONPATH', join( ';', map { $pytool->path_for_python( $_, true ) } @sp_dirs ) );
    }
    else {
        $ctx->add_pathenv( 'PYTHONPATH', @sp_dirs );
    }
};
#
on_test sub ($ctx) {
    $ctx->run( 'aqt', '-h' );
};
