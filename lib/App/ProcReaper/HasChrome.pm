=head1 NAME

App::ProcReaper::HasChrome - role for anything App::ProcReaper-related that needs a chrome

=cut

=head1 SYNOPSIS

Have a look to App::ProcReaper for a full-blown real life
usage example.

=cut

use MooseX::Declare;

role App::ProcReaper::HasChrome with MooseX::Getopt::Dashes {

    use App::ProcReaper::Chrome;

    has 'chrome' => (
        is       => 'rw',
        isa      => 'App::ProcReaper::Chrome',
        traits   => [ 'NoGetopt', 'NoConfigFile' ],
        required => 1,
        handles  => [ qw( syslog facility fatal error warn info debug ) ],
        default  => sub { App::ProcReaper::Chrome->new() },
    );

}


=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

no MooseX::Declare;
1; # End of App::ProcReaper::HasChrome
