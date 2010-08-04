=head1 NAME

App::ProcReaper::Chrome - chrome class for applications based on App::ProcReaper

=cut

=head1 SYNOPSIS

Have a look to App::ProcReaper, App::ProcReaper::Standalone and
App::ProcReaper::Daemon for full-blown real life usage examples.

=cut

use MooseX::Declare;
# use MooseX::StrictConstructor;

class App::ProcReaper::Chrome {

    # force the role application in correct order
    with 'App::ProcReaper::HasVerbose';
    with 'App::ProcReaper::HasLogger';

}

=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

# no Moose;
1; # End of App::ProcReaper::Chrome
