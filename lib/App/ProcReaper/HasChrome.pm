package App::ProcReaper::HasChrome;

=head1 NAME

App::ProcReaper::HasChrome - role for anything App::ProcReaper-related that needs a chrome

=cut

=head1 SYNOPSIS

Have a look to App::ProcReaper for a full-blown real life
usage example.

=cut

use Moose::Role;

with 'MooseX::Getopt::Dashes';
use App::ProcReaper::Chrome;

has 'chrome' => (
    is       => 'rw',
    isa      => 'App::ProcReaper::Chrome',
    traits   => [ 'NoGetopt', 'NoConfigFile' ],
    required => 1,
    handles  => [ qw( syslog facility fatal error warn info debug ) ],
    default  => sub { App::ProcReaper::Chrome->new() },
);


=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

no Moose;
1; # End of App::ProcReaper::HasChrome
