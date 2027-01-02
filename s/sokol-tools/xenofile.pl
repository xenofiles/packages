use File::Copy  ();
use File::Spec  ();
use Xeno::Fetch ();
use Xeno::Util  ();
use xenofile;
name 'sokol-tools';
kind 'binary';
homepage 'https://github.com/floooh/sokol-tools';
description 'Command line tools for use with sokol headers';
license 'MIT';
add_urls 'https://github.com/floooh/sokol-tools.git', alias => 'github';
add_versions 'github:2025.02.10' => '227e74250e853c0e02e8c77accbe8b31111410be';
add_tool_deps 'cmake', 'python@>=3.0';
on_check sub ($ctx) {
    die "sokol-tools only supports macosx, linux, or windows hosts\n" unless $ctx->host_abi->is_plat(qw[macosx linux windows]);
};
on_install sub ($ctx) {
    my $parent   = ( File::Spec->splitpath( $ctx->src_dir ) )[1];
    my $fips_dir = File::Spec->catdir( $parent, 'fips' );
    Xeno::Fetch->new->checkout_git( 'https://github.com/floooh/fips.git', $fips_dir, ref => '3fb2f75b8735552c4aae96d4c83d9aa18e6a2800' )
        unless -d $fips_dir;
    if ( $ctx->is_linux ) {
        $ctx->replace_in_file( 'src/shdc/CMakeLists.txt', '-static', '', plain => true );
    }
    elsif ( $ctx->is_windows ) {
        my $win_tc = File::Spec->catfile( $fips_dir, 'cmake-toolchains', 'windows.cmake' );
        $ctx->replace_in_file( $win_tc, '/WX', '', plain => true ) if -f $win_tc;
    }
    my @configs = ( '-DCMAKE_BUILD_TYPE=' . ( $ctx->is_debug ? 'Debug' : 'Release' ) );
    require Xeno::Tool::Cmake;
    my $cm = Xeno::Tool::Cmake->new;
    $cm->configure( $ctx, \@configs );
    $cm->build($ctx);
    my $deploy = File::Spec->catdir( $parent, 'fips-deploy', 'sokol-tools' );
    my $bindir = File::Spec->catdir( $ctx->stage_dir, 'bin' );
    Xeno::Util::ensure_dir($bindir);

    if ( -d $deploy ) {
        opendir my $dh, $deploy or die "Cannot read '$deploy': $!\n";
        for my $f ( readdir $dh ) {
            my $src = File::Spec->catfile( $deploy, $f );
            next unless -f $src;
            my $dst = File::Spec->catfile( $bindir, $f );
            File::Copy::copy( $src, $dst ) or die "copy failed: $!\n";
            chmod 0755, $dst unless $ctx->is_windows;
        }
        closedir $dh;
    }
    $ctx->add_env( 'PATH', 'bin' );
};
on_test sub ($ctx) {
    $ctx->run( 'sokol-shdc', '-h' ) unless $ctx->is_cross;
};
