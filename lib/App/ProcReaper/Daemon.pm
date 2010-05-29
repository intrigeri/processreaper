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
use MooseX::StrictConstructor;
extends 'App::ProcReaper';
with 'MooseX::Daemonize';
with 'MooseX::Getopt::Dashes';

use App::ProcReaper::Job;
use Config::Any ();
use Data::Dumper;
use MooseX::Types::Path::Class qw( File );


=head1 ATTRIBUTES

=cut

has configfile => (
    is => 'ro',
    isa => File,
    coerce => 1,
    required => 1,
    default => File::Spec->catfile( '/', 'etc', 'procreaper', 'daemon.yml'),
);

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
has '+progname' => (
    metaclass => 'NoGetopt',
);

has '+pidbase' => (
    metaclass => 'NoGetopt',
);

has '+stop_timeout' => (
    metaclass => 'NoGetopt',
);

has '+basedir' => (
    metaclass => 'NoGetopt',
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

=head2 after is_daemon

When the is_daemon attribute changes, accordingly set the syslog one.

=cut
after is_daemon => sub {
    my $self = shift;

    if (@_) {
        if ($self->is_daemon && ! $self->foreground) {
            $self->syslog(1);
        }
    }
};

=head2 after syslog

When the syslog attribute changes, propagate it to each job.

=cut
after syslog => sub {
    my $self = shift;

    if (@_) {
        map { $_->syslog($self->syslog) } @{$self->jobs};
    }
};

=head1 CONSTRUCTORS

=cut

=head2 BUILD

The post-construction method.

- Read and validate configuration from file.

=cut
sub BUILD {
    my $self  = shift;

    if ( $self->command eq 'start' ) {

        $self->readConfigFile($self->configfile);

        # propagate the dry_run and verbose attributes to each job
        map { $_->dry_run($self->dry_run) } @{$self->jobs};
        map { $_->verbose($self->verbose) } @{$self->jobs};

        $self->debug(Dumper($self));
    }
}

=head1 METHOD MODIFIERS

=cut

=head1 METHODS

=cut

=head2 runJobs

=cut
sub runJobs {
    my $self = shift;

    $self->debug("In App::ProcReaper::Daemon::runJobs");

    map { $_->run() } @{$self->jobs};
}

=head2 readConfigFile

Read configuration from the file passed as a parameter
and apply it to the object.

=cut
sub readConfigFile {
    my $self = shift;
    my $file = shift;

    my $raw_cfany = Config::Any->load_files({
        use_ext => 1,
        files => [ $file ]
    } );

    unless ( $raw_cfany->[0] && exists $raw_cfany->[0]->{$file} ) {
        $self->fatal(3, "Specified configfile ($file) does not exist, "
                         . "is empty, or is not readable.");
    }

    my $raw_config = $raw_cfany->[0]->{$file};

    die "configfile must represent a hash structure"
        unless $raw_config && ref $raw_config && ref $raw_config eq 'HASH';

    map {
        if (App::ProcReaper::Daemon->can($_)) {
            $self->$_($raw_config->{$_})
                or $self->fatal(4, "Could not set parameter: $_.");
        }
        else {
            $self->fatal(5, "Invalid parameter ($_) in configuration file.");
        }
    } keys %{$raw_config};

    return;
}

=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

no Moose;
1; # End of App::ProcReaper::Daemon
