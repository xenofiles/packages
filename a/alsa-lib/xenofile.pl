use v5.40;
use xenofile;
#
name 'alsa-lib';
homepage 'https://alsa-project.org/wiki/Main_Page';
description 'The Advanced Linux Sound Architecture (ALSA) library';
license 'LGPL-2.1';
#
add_urls home   => 'https://www.alsa-project.org/files/pub/lib/alsa-lib-$(version).tar.bz2';
add_urls github => 'https://github.com/alsa-project/alsa-lib/archive/refs/tags/v$(version).tar.gz';
add_versions
    'home:1.2.10'   => 'c86a45a846331b1b0aa6e6be100be2a7aef92efd405cf6bac7eef8174baa920e',
    'github:1.2.10' => 'f55749847fd98274501f4691a2d847e89280c07d40a43cdac43d6443f69fc939';
#
add_configs versioned => { type => 'bool', default => true, description => 'Pass flag --without-versioned' };
add_syslinks qw[pthread dl m], when => { plat => 'linux' };
add_extsources 'pacman::alsa-lib', 'apt::libasound2-dev', when => { plat => 'linux' };
#
on_check sub ($ctx) {
    die "alsa-lib is only supported on Linux\n" unless $ctx->is_linux;
};
#
on_install sub ($ctx) {
    my @configs;
    push @configs, '--enable-debug'      if $ctx->is_debug;
    push @configs, '--without-versioned' if $ctx->option('versioned');
    $ctx->autotools_install( \@configs );
};
#
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'snd_pcm_open', includes => 'alsa/asoundlib.h' ) or die "snd_pcm_open link test failed\n";
};
