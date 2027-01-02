use File::Copy;
use File::Spec;
use Xeno::Util;
use xenofile;
#
name 'raygui';
kind 'header_only';
homepage 'https://github.com/raysan5/raygui';
description 'A simple and easy-to-use immediate-mode gui library';
license 'zlib';
#
add_urls
    archive => 'https://github.com/raysan5/raygui/archive/refs/tags/$(version).tar.gz',
    github  => 'https://github.com/raysan5/raygui.git';
#
add_versions
    'archive:5.0' => '0f194c4a5e837c0930aca0b6315db45d00f76fa0052d841eea94598d390c39d6',
    'archive:4.0' => '299c8fcabda68309a60dc858741b76c32d7d0fc533cdc2539a55988cee236812',
    'archive:3.2' => '23fb86a0c5fd8216e31c396c5f42de5f11c71f940078fb7d65aa1c39f3895c79',
    'archive:3.0' => 'a510eb6efb524dfc8a1a7072bab3d4182a550f9fe86d315ff13a59cfc707f877';
#
add_versions "github:$_" => $_ for qw[5.0 4.0 3.2 3.0];
#
add_deps 'raylib@6.*';
#
add_configs 'implementation', description => 'Define implementation.', default => false, type => 'bool';

# Preserve upstream typo as an alias
add_configs 'implemention', description => 'Define implementation (alias).', default => false, type => 'bool';
#
add_includedirs 'include';
#
on_check sub ($ctx) {
    die "raygui only supports windows, linux, or macosx\n" unless $ctx->is_plat(qw[windows linux macosx]);
};
#
on_load sub ($ctx) {
    if ( $ctx->option('implementation') || $ctx->option('implemention') ) {
        $ctx->add_defines('RAYGUI_IMPLEMENTATION');
    }
};
#
on_install sub ($ctx) {
    my $src = File::Spec->catdir( $ctx->src_dir,   'src' );
    my $inc = File::Spec->catdir( $ctx->stage_dir, 'include' );
    Xeno::Util::ensure_dir($inc);
    #
    opendir my $dh, $src or die "Cannot open '$src': $!\n";
    for my $entry ( readdir $dh ) {
        next if $entry eq '.' || $entry eq '..';
        my $f = File::Spec->catfile( $src, $entry );
        File::Copy::copy( $f, File::Spec->catfile( $inc, $entry ) ) if -f $f;
    }
    closedir $dh;
};
#
on_test sub ($ctx) {
    my @extra_defs;
    if ( !$ctx->option('implementation') && !$ctx->option('implemention') ) {
        @extra_defs = ( defines => ['RAYGUI_IMPLEMENTATION'] );
    }
    die "raygui C snippet test failed\n" unless $ctx->check_csnippets(
        <<~'C',
        #include <raygui.h>
        void test(void) {
            InitWindow(100, 100, "hello world!");
            GuiSetStyle(TEXTBOX, 0, 0);
        }
        C
        @extra_defs
    );
};
