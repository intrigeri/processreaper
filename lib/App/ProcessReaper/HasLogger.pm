=head1 NAME

App::ProcessReaper::HasLogger - role providing a logger attribute for App::ProcessReaper

=cut

=head1 SYNOPSIS

Have a look to App::ProcessReaper for a full-blown real life
usage example.

=cut

use MooseX::Declare;

role App::ProcessReaper::HasLogger with MooseX::Getopt::Dashes {

requires 'verbose';
use App::ProcessReaper::Logger;

=head1 ATTRIBUTES

=cut

has 'logger' => (
    is       => 'rw',
    isa      => 'App::ProcessReaper::Logger',
    traits => [ 'NoGetopt', 'NoConfigFile' ],
    required => 1,
    handles  => [ qw( syslog facility fatal error warn info debug ) ],
    default  => sub { App::ProcessReaper::Logger->new() },
);


=head1 CONSTRUCTORS

=cut

=head2 BUILD

The post-construction method.

=cut
method BUILD {
    $self->logger->verbose($self->verbose);
}


=head1 METHOD MODIFIERS

=cut

=head2 after verbose

Propagate the verbose attribute to the logger object.

=cut
after verbose ($newval?) {
    if (defined $newval) {
        $self->logger->verbose($self->verbose);
    }
}

}

no MooseX::Declare;
1; # End of App::ProcessReaper::HasLogger
