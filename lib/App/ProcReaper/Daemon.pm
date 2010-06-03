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
use Carp;
use Config::Any ();
use Data::Dumper;
use English qw( -no_match_vars );
use File::Find::Rule;
use MooseX::Types::Path::Class qw( File Dir );


=head1 ATTRIBUTES

=cut

has configfile => (
    documentation => 'Configuration file to read',
    traits => [ 'NoGetopt', 'NoConfigFile' ],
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
    traits => [ 'Array', 'NoGetopt', 'NoConfigFile' ],
    isa => 'App::ProcReaper::ArrayRefOfJobs',
    is => 'rw',
    coerce => 1,
    required => 1,
    default => sub { [] },
    handles => {
        add_job => 'push',
    },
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

        $self->debug("Configuration files extensions supported by Config::Any are: "
                         . join(', ', Config::Any->extensions()) . ".");

        $self->applyDaemonConfig( $self->findAndReadDaemonConfig() );
        $self->applyJobsConfig(   $self->findAndReadJobsConfig()   );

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


=head1 FUNCTIONS

=cut

=head2 jobConfigFiles

Return the list of jobs configuration files found in the directory
passed as an argument.

=cut
sub jobConfigFiles {
    my $jobs_dir = shift;

    if (! -d $jobs_dir) {
        croak "The jobs directory ($jobs_dir) does not exist.";
    }

    my @exclude_globs = qw/.* *.disabled *.dpkg-old *.dpkg-dist *.dpkg-new *..dpkg-tmp/;
    my @include_globs = map "*.$_", Config::Any->extensions();

    my $rule =  File::Find::Rule->new;
    return $rule->file()
        ->name( @include_globs )
        ->not( $rule->new->name( @exclude_globs ) )
        ->maxdepth(1)
        ->in($jobs_dir);
}


=head1 METHODS

=cut

=head2 runJobs

Run all configured jobs.

=cut
sub runJobs {
    my $self = shift;

    $self->debug("In App::ProcReaper::Daemon::runJobs");

    map { $_->run() } @{$self->jobs};
}

=head2 applyDaemonConfig

Apply to the daemon object the configuration passed as a hash.

=cut
sub applyDaemonConfig {
    my $self = shift;
    my %config = @_;

    map {
        if (App::ProcReaper::Daemon->can($_)) {
            my $attr = $self->meta->get_attribute($_);
            if (defined $attr) {
                if (! defined $attr->get_write_method) {
                    $self->fatal(8, "The '$_' setting is forbidden in the configuration file.");
                }
                if ($attr->does('App::ProcReaper::Meta::Attribute::Trait::NoConfigFile')) {
                    $self->fatal(8, "The '$_' setting is forbidden in the configuration file.");
                }
            }
            # Delegated methods are not attributes, but can still be used as
            # write methods.
            # else {
            #     $self->debug("FIXME: App::ProcReaper::Daemon->can($_), "
            #                      . "but $_ is not known as an attribute.");
            # }
            $self->$_($config{$_})
                or $self->fatal(4, "Could not set parameter: $_.");
        }
        else {
            $self->fatal(5, "Invalid parameter ($_) in configuration file.");
        }
    } keys %config;

    return;
}

=head2 findAndReadDaemonConfig

Find a daemon configuration file, read it, and return the
configuration as a hash.

This method tries to find a configuration file written in a supported
format, called daemon.EXT, lying in $self->configdir.

=cut
sub findAndReadDaemonConfig {
    my $self = shift;

    if (! -d $self->configdir) {
        croak "The configuration directory (" . $self->configdir . ") does not exist.";
    }

    my $raw_cfany = Config::Any->load_stems({
        use_ext => 1,
        stems => [ File::Spec->catfile($self->configdir, 'daemon') ],
    } );

    if (@{$raw_cfany} > 1) {
        $self->fatal(3, "More than one daemon configuration file was found in the "
                         . "configuration directory (" . $self->configdir . ").");
    }
    if (@{$raw_cfany} < 1) {
        $self->fatal(3, "No supported configuration file could be found in the "
                         . "configuration directory (" . $self->configdir . ").");
    }

    my @keys = keys %{$raw_cfany->[0]};
    $self->_set_configfile($keys[0]);

    $self->debug("Using the found daemon configuration file: " . $self->configfile);

    my $raw_config = $raw_cfany->[0]->{$self->configfile};
    $self->fatal(7, "The configuration file must represent a hash structure")
        unless $raw_config && ref $raw_config && ref $raw_config eq 'HASH';

    return %{$raw_config};
}

=head2 applyJobsConfig

Add the passed list of jobs objects to $self->jobs.

=cut
sub applyJobsConfig {
    my $self = shift;

    map { $self->add_job($_) } @_;
}

=head2 findAndReadJobsConfig

Find and load jobs configuration from $self->configdir/jobs.d/.

=cut
sub findAndReadJobsConfig {
    my $self = shift;

    my $jobs_dir = File::Spec->catdir( $self->configdir, 'jobs.d' );

    my @job_files = eval { jobConfigFiles($jobs_dir) };
    if ($EVAL_ERROR) {
        $self->fatal(3, "$EVAL_ERROR");
    }
    if (! @job_files) {
        $self->fatal(3, "No supported job configuration file could be found in the "
                         . "jobs directory ($jobs_dir).");
    }
    $self->debug("Using found jobs files: " . join(', ', @job_files));

    # load jobs configuration files
    my $raw_cfany = Config::Any->load_files({
        use_ext => 1,
        files => \@job_files,
    });
    if (@{$raw_cfany} < 1) {
        $self->fatal(3, "No supported job configuration file could be found in the "
                         . "jobs directory ($jobs_dir)");
    }

    # create and return jobs objects
    return map {
        my $job = eval { App::ProcReaper::Job->newFromConfig($_); };
        if ($EVAL_ERROR) {
            $self->fatal(8, "Could not create job object:\n$EVAL_ERROR");
        }
        return $job;
    } @{$raw_cfany};
}

=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

no Moose;
__PACKAGE__->meta->make_immutable(inline_constructor => 0);
1; # End of App::ProcReaper::Daemon
