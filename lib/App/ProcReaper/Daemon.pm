package App::ProcReaper::Daemon;

=head1 NAME

App::ProcReaper::Daemon - daemon mode for App::ProcReaper

=cut

=head1 SYNOPSIS

Have a look to bin/procreaper for a full-blown real life usage example.

=cut

use MooseX::Types::DateTimeX qw(Duration);
use MooseX::Getopt::OptionTypeMap;
MooseX::Getopt::OptionTypeMap->add_option_type_to_map( Duration, '=s' );

use Moose;
extends 'App::ProcReaper';
with 'MooseX::Daemonize';
with 'MooseX::Getopt::Dashes';

=head1 ATTRIBUTES

=cut

has 'delay' => (
    documentation => 'Time to wait between each pass (must be understandable by Time::Duration::Parse)',
    traits => [ 'Getopt' ],
    cmd_flag => 'every',
    isa => Duration,
    is => 'rw',
    coerce => 1,
    required => 1,
    default => '5 minutes',
);

# hide a few attributes of MooseX::Daemonize from getopt
has progname => (
    metaclass => 'NoGetopt',
    default => 'procreaper',
    is => 'ro',
);

has pidbase => (
    metaclass => 'NoGetopt',
    default => '/var/run',
    is => 'ro',
);

has stop_timeout => (
    metaclass => 'NoGetopt',
    default => 2,
    is => 'ro',
);

has basedir => (
    metaclass => 'NoGetopt',
    default   => '/',
    is        => 'ro',
);


=head1 METHOD MODIFIERS

=head2 after start

=cut
after start => sub {
    my $self = shift;

    return unless $self->is_daemon;

    while (1) {
        $self->reap();
        sleep $self->delay;
    }
};


=head1 METHODS

=cut

=head2 _usage_format

Override MooseX::Getopt::Basic's default format to take care
of the daemon commands.

=cut
sub _usage_format {
    return "usage: %c ( status | restart | stop | start %o )";
}


=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

no Moose;
1; # End of App::ProcReaper::Daemon
