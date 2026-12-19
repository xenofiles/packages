use v5.40;
use File::Spec;
use Xeno;
use Xeno::ABI;
use Xeno::Recipe;
use Xeno::Recipe::Context;
use Xeno::Repo;
use Xeno::Store;
#
say "Perl v$], OS: $^O, Arch: " . ( $Config::Config{archname} // 'unknown' );
say "Host ABI: " . Xeno::ABI->host_abi->abi_key;
#
my $root = -d 'recipes' ? 'recipes' : '.';
my @files;
opendir my $dh, $root or die $!;
#
for my $s ( sort grep { !/\A\./ } readdir $dh ) {
    my $sp = File::Spec->catdir( $root, $s );
    if ( $root ne '.' && -f $sp && $s =~ /\.pl\z/ ) {
        push @files, { name => ( $s =~ s/\.pl\z//r ), path => $sp, shard => undef };
        next;
    }
    next unless -d $sp && length($s) == 1 && $s =~ /\A[a-z0-9_]\z/;
    opendir my $sdh, $sp or next;
    for my $e ( sort grep { !/\A\./ } readdir $sdh ) {
        my $ep = File::Spec->catdir( $sp, $e );
        if ( -f $ep && $e =~ /\.pl\z/ ) {
            push @files, { name => ( $e =~ s/\.pl\z//r ), path => $ep, shard => $s };
        }
        elsif ( -d $ep ) {
            for my $fn ( 'xenofile.pl', "$e.pl" ) {
                my $c = File::Spec->catfile( $ep, $fn );
                if ( -f $c ) { push @files, { name => $e, path => $c, shard => $s }; last }
            }
        }
    }
}
die "No recipes found under '$root'\n" unless @files;
my $is_filtered = false;

# Filter files if smart diff or manual target is active
if ( defined $ENV{XENO_TARGET_RECIPE} && $ENV{XENO_TARGET_RECIPE} ne '' ) {
    my $target = lc( trim( $ENV{XENO_TARGET_RECIPE} ) );
    @files       = grep { lc( $_->{name} ) eq $target } @files;
    $is_filtered = true if @files == 1;
    say 'Targeting single recipe override: ' . $target;
}
elsif ( defined $ENV{XENO_CHANGED_FILES} && $ENV{XENO_CHANGED_FILES} ne '' ) {
    my %changed_names;
    for my $line ( split /\r?\n/, $ENV{XENO_CHANGED_FILES} ) {
        $line = trim($line);
        if ( $line =~ m{^recipes[/\\](?:[a-z0-9_][/\\])?([A-Za-z0-9._+-]+)[/\\]}i || $line =~ m{^recipes[/\\]([A-Za-z0-9._+-]+)\.pl\z}i ) {
            $changed_names{ lc($1) } = 1;
        }
    }
    if (%changed_names) {
        my @filtered = grep { $changed_names{ lc( $_->{name} ) } } @files;
        if (@filtered) {
            @files       = @filtered;
            $is_filtered = true if @files == 1;
            say 'Smart diff filtering active: testing ' . scalar(@files) . ' modified recipe(s): ' . join( ', ', map { $_->{name} } @files );
        }
        else {
            say 'No recipe files modified in diff; validating all recipes as fallback.';
        }
    }
}
my $repo = Xeno::Repo->new( local_dirs => [$root], repos => [], offline => 1 );
my %seen = map { $_ => 1 } $repo->list_names;
my @abis = (
    [ 'linux-x64-gnu',    'linux-x64-gnu' ],
    [ 'linux-a64-gnu',    'linux-a64-gnu' ],
    [ 'macosx-a64-apple', 'macosx-a64-apple' ],
    [ 'windows-x64-msvc', 'windows-x64-msvc' ],
    [ 'windows-x64-ucrt', 'windows-x64-ucrt' ]
);
my ( @success, @failures );
for my $rf (@files) {
    my $rname  = $rf->{name};
    my $rec_ok = eval {
        die "Repo::list_names missed '$rname'\n" unless $seen{$rname};
        die "Shard mismatch '$rname'\n" if defined( $rf->{shard} ) && Xeno::Recipe->shard_for($rname) ne $rf->{shard};
        my $rec = Xeno::Recipe->load_file( $rf->{path} );
        die "Name mismatch in '$rf->{path}': " . $rec->name . "\n" unless $rec->name eq $rname;
        my @avail   = $rec->available_versions;
        my $tested  = 0;
        my $skipped = 0;
        for my $pair (@abis) {
            my ( $ta, $ha ) = map { Xeno::ABI->parse($_) } @$pair;
            my ($coerced) = $rec->coerce_options( {}, $ta, $ha );
            my $pctx      = Xeno::Recipe::Context->new( recipe => $rec, abi => $ta, host_abi => $ha, options => $coerced );
            my @cands     = $rec->matching_versions( undef, $pctx );
            if ( @avail && !@cands ) {
                $skipped++;
                next;
            }
            my $ev = eval { $rec->evaluate( $ta, host_abi => $ha ) };
            if ( my $err = $@ ) {
                if ( $err =~ /unsupported|only supports|only support/i ) {
                    $skipped++;
                    next;
                }
                die $err;
            }
            die "No version for $rname on $ta\n" unless defined $ev->{version} && $ev->{version} ne '';
            for my $src ( $ev->{sources}->@* ) {
                die "Unexpanded \$(version) in $rname: $src->{url}\n"
                    if ref($src) eq 'HASH' && defined $src->{url} && $src->{url} =~ /\$\((?:version|ver)\)/;
            }
            $tested++;
        }
        die "Recipe '$rname' evaluated 0 compatible ABIs ($skipped skipped)\n" if $tested == 0 && $skipped > 0;
        if ($is_filtered) {
            say "-> Single recipe filter active. Running real-world live test build for '$rname'...";
            my $host_abi = Xeno::ABI->host_abi;
            my $xeno     = Xeno->new(
                store       => Xeno::Store->new(),
                target_abi  => $host_abi,
                host_abi    => $host_abi,
                recipe_dirs => [$root],
                repo_dir    => '',
                no_system   => false
            );
            my $receipt = $xeno->test( $rname, skip_test => false );
            die "Live test build for '$rname' returned no receipt\n" unless defined $receipt;
            say '-> Live test build successful! Stored at: ' . $receipt->prefix;
        }
        1;
    };
    if ($rec_ok) {
        push @success, $rname;
        say '  [PASS] ' . $rname;
    }
    else {
        my $err = $@;
        chomp $err;
        push @failures, { name => $rname, error => $err };
        say "  [FAIL] $rname => $err";
    }
}
say 'Passed: ' . scalar(@success) . ' / ' . scalar @files;
say 'Failed: ' . scalar @failures;
if (@failures) {
    say "\nFailure Details:";
    for my $f (@failures) {
        say " - $f->{name}: $f->{error}";
    }
    exit 1;
}
