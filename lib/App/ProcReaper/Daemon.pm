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

use App::ProcReaper::Job;
use Sys::Syslog qw(:standard :macros);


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

has 'jobs' => (
    documentation => "The list of App::ProcReaper::Job's to run",
    traits => [ 'NoGetopt' ],
    isa => 'App::ProcReaper::ArrayRefOfJobs',
    is => 'rw',
    coerce => 1,
    required => 1,
    default => sub { [] },
);

has 'command' => (
    documentation => 'The start/stop/status passed on the command line',
    traits => [ 'NoGetopt' ],
    isa => 'Str',
    is => 'rw',
    required => 1,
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

Run the daemon infinite loop.

=cut
after start => sub {
    my $self = shift;

    return unless $self->is_daemon;

    while (1) {
        $self->runJobs();
        sleep $self->delay->in_units('seconds');
    }
};

=head2 around displayMessage

=cut
around displayMessage => sub {
    my $inner = shift;
    my $self  = shift;
    my $level = shift;
    my ($msg) = @_;

    if ( $self->foreground || ! $self->is_daemon ) {
        return $self->$inner($level, $msg);
    }
    else {
        return $self->logMessage($level, $msg);
    }

    return;
};

=head1 CONSTRUCTORS

=cut

=head2 BUILD

=cut
sub BUILD {
    openlog('procreaper', 'ndelay,pid', LOG_DAEMON);
}


=head1 METHODS

=cut

=head2 runJobs

=cut
sub runJobs {
    my $self = shift;

    map { $_->run() } @{$self->jobs};
}

=head2 logMessage

Log a message to syslog.

=cut
sub logMessage {
    my $self      = shift;
    my $level_num = shift;
    my $msg       = shift;

    my $level_str = $self->intToLogLevel($level_num);

    if ( defined $level_str ) {
        return syslog($level_str, $msg);
    }

    return;
}

=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

no Moose;
1; # End of App::ProcReaper::Daemon
