=head1 NAME

App::ProcReaper::Standalone - the standalone (non-daemon)
App::ProcReaper program class.

=cut

=head1 SYNOPSIS

Have a look to bin/procreader for a full-blown real life usage example.

=cut

use MooseX::Declare;
use MooseX::StrictConstructor;

class App::ProcReaper::Standalone extends App::ProcReaper::Job extends App::ProcReaper {

    use Data::Dumper::Concise;

    method BUILD {
        $self->debug(Dumper($self));
    }

}

=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

no MooseX::Declare;
1; # End of App::ProcReaper::Standalone
