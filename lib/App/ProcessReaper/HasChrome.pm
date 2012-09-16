=head1 NAME

App::ProcessReaper::HasChrome - role for anything App::ProcessReaper-related that needs a chrome

=cut

=head1 SYNOPSIS

Have a look to App::ProcessReaper for a full-blown real life
usage example.

=cut

use MooseX::Declare;

role App::ProcessReaper::HasChrome with MooseX::Getopt::Dashes {

    use App::ProcessReaper::Chrome;

    has 'chrome' => (
        is       => 'rw',
        isa      => 'App::ProcessReaper::Chrome',
        traits   => [ 'NoGetopt', 'NoConfigFile' ],
        required => 1,
        handles  => [ qw( syslog facility fatal error warn info debug ) ],
        default  => sub { App::ProcessReaper::Chrome->new() },
    );

}


=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

no MooseX::Declare;
1; # End of App::ProcessReaper::HasChrome
