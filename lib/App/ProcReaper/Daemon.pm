package App::ProcReaper::Daemon;

=head1 NAME

App::ProcReaper::Daemon - daemon mode for App::ProcReaper

=cut

=head1 SYNOPSIS

Have a look to bin/procreaper for a full-blown real life usage example.

=cut

use Moose;
use MooseX::StrictConstructor;

use MooseX::Types::DateTimeX qw(Duration);
use MooseX::Getopt::OptionTypeMap;
MooseX::Getopt::OptionTypeMap->add_option_type_to_map( Duration, '=s' );

extends 'App::ProcReaper';
with 'MooseX::Daemonize';
with 'MooseX::Getopt::Dashes';

use App::ProcReaper::Job;
use Config::Any ();
use Data::Dumper;
use MooseX::Types::Path::Class qw( File Dir );


=head1 ATTRIBUTES

=cut

has configfile => (
    documentation => 'Configuration file to read',
    is => 'ro',
    isa => File,
    coerce => 1,
    required => 0,
    default => undef,
    predicate => 'has_configfile',
    writer    => '_set_configfile',
);

has configdir => (
    documentation => 'Directory where the configuration file can be found',
    is => 'ro',
    isa => Dir,
    coerce => 1,
    required => 1,
    default => File::Spec->catdir( '/', 'etc', 'procreaper' ),
);

has 'every' => (
    documentation => 'Time to wait between each pass (must be understandable by Time::Duration::Parse)',
    traits => [ 'NoGetopt' ],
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
    documentation => 'The start/stop/restart/status passed on the command line',
    traits => [ 'NoGetopt', 'NoConfigFile' ],
    isa => 'Str',
    is => 'ro',
    required => 1,
);

# slightly change some inherited attributes
has '+verbose' => (
    documentation => 'Logging level: fatal, error, warn, info, debug, trace',
);

has '+foreground' => (
    documentation => "Do not fork into background",
    traits        => [qw/NoConfigFile/],
);

has '+pidbase' => (
    documentation => 'Directory where the daemon PID file shall be written',
    traits        => [qw/NoConfigFile/],
);

has '+pidfile' => (
    documentation => "File where the daemon PID shall be written",
    traits        => [qw/NoConfigFile/],
);

has '+progname' => (
    metaclass => 'NoGetopt',
    default   => 'procreaper',
    traits        => [qw/NoConfigFile/],
);

has '+stop_timeout' => (
    metaclass => 'NoGetopt',
    traits        => [qw/NoConfigFile/],
);

has '+basedir' => (
    metaclass => 'NoGetopt',
    traits        => [qw/NoConfigFile/],
);

# force these inherited attributes, that have the NoConfigFile trait
# applied, to appear in $self->meta->get_attribute,
# so that a clear error message is displayed when setting these in
# the config file.
has '+logger' => ();

=head1 METHOD MODIFIERS

=head2 after start

Run the daemon infinite loop.

=cut
after start => sub {
    my $self = shift;

    return unless $self->is_daemon;

    while (1) {
        $self->runJobs();
        sleep $self->every->in_units('seconds');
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
        else {
            $self->syslog(0);
        }
    }

};

=head1 CONSTRUCTORS

=cut

=head2 BUILD

The post-construction method.

- Read and validate configuration from file.
- Propagate settings to the configured jobs.

=cut
sub BUILD {
    my $self  = shift;

    if ( $self->command =~ /^(start|restart)$/ ) {

        $self->readConfigFile();

        # propagate the dry_run attribute, when true, to each job
        if ($self->dry_run) {
            map { $_->dry_run(1) } @{$self->jobs};
        }

        # propagate the verbose attribute and logger object to each job
        map { $_->verbose($self->verbose) } @{$self->jobs};
        map { $_->logger($self->logger)   } @{$self->jobs};

        $self->debug(Dumper($self));
    }
}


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

Read configuration from file, and apply it to the object.

If the configfile attribute is set, read configuration from that file.
Else, try to find a configuration file written in a supported format,
called daemon.EXT, lying in $self->configdir.

=cut
sub readConfigFile {
    my $self = shift;

    my $raw_cfany;
    my $raw_config;

    if ($self->has_configfile) {
        $raw_cfany = Config::Any->load_files({
            use_ext => 1,
            files => [ $self->configfile ],
        } );
        unless ( $raw_cfany->[0] && exists $raw_cfany->[0]->{$self->configfile} ) {
            $self->fatal(3, "Specified configfile ($self->configfile) does not exist, "
                             . "is empty, or is not readable.");
        }
    }
    else {
        $raw_cfany = Config::Any->load_stems({
            use_ext => 1,
            stems => [ File::Spec->catfile($self->configdir, 'daemon') ],
        } );
        my @keys = keys %{$raw_cfany->[0]};
        unless ( $raw_cfany->[0] && @keys > 0 && exists $keys[0] ) {
            $self->fatal(3, "No supported configuration file could be found in "
                             . $self->configdir );
        }
        $self->_set_configfile($keys[0]);
    }

    $raw_config = $raw_cfany->[0]->{$self->configfile};

    die "The configuration file must represent a hash structure"
        unless $raw_config && ref $raw_config && ref $raw_config eq 'HASH';

    map {
        # FIXME: check the attribute to make sure it is rw, so that error
        # messages on unknown / RO attributes are more clear.
        # How? Moose::Meta::Attribute has no is_rw, is_ro or similar method :/
        if (App::ProcReaper::Daemon->can($_)) {
            my $attr = $self->meta->get_attribute($_);
            if (defined $attr
                    && $attr->does('App::ProcReaper::Meta::Attribute::Trait::NoConfigFile')) {
                $self->fatal(8, "The '$_' setting is forbidden in the configuration file.");
            }
            else {
                $self->$_($raw_config->{$_})
                    or $self->fatal(4, "Could not set parameter: $_.");
            }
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
