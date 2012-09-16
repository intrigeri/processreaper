use strict;
use warnings;
use Test::More ();

Test::More::plan('no_plan');

use File::Spec;
use Module::Pluggable::Object;
eval { require Win32; };

# progs
my @progs=File::Spec->catfile("bin", "processreaper");
foreach my $file (@progs) {
        Test::More::ok(system("perl -c $file") eq 0, $file);
}

# libs
my $finder = Module::Pluggable::Object->new(
               search_path => [ 'App::ProcessReaper' ],
             );
foreach my $class (grep !/\.ToDo/,
                   sort do { local @INC = ('lib'); $finder->plugins }) {
  Test::More::use_ok($class);
}
