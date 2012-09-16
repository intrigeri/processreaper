=head1 NAME

App::ProcessReaper::Chrome - chrome class for applications based on App::ProcessReaper

=cut

=head1 SYNOPSIS

Have a look to App::ProcessReaper, App::ProcessReaper::Standalone and
App::ProcessReaper::Daemon for full-blown real life usage examples.

=cut

use MooseX::Declare;
# use MooseX::StrictConstructor;

class App::ProcessReaper::Chrome {

    # force the role application in correct order
    with 'App::ProcessReaper::HasVerbose';
    with 'App::ProcessReaper::HasLogger';

}

=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

# no Moose;
1; # End of App::ProcessReaper::Chrome
