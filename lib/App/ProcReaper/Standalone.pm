package App::ProcReaper::Standalone;

=head1 NAME

App::ProcReaper::Standalone - the standalone (non-daemon)
App::ProcReaper program class.

=cut

=head1 SYNOPSIS

Have a look to bin/procreader for a full-blown real life usage example.

=cut

use Moose;
use MooseX::StrictConstructor;
extends 'App::ProcReaper::Job', 'App::ProcReaper';

=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

no Moose;
__PACKAGE__->meta->make_immutable(inline_constructor => 0);
1; # End of App::ProcReaper::Standalone
