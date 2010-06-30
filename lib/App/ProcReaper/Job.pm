package App::ProcReaper::Job;

=head1 NAME

App::ProcReaper::Job - an App::ProcReaper job

=cut

=head1 SYNOPSIS

Have a look to App::ProcReaper::Standalone and App::ProcReaper::Daemon
for full-blown real life usage examples.

=cut

use MooseX::Types::DateTimeX qw(Duration);

use Moose;
with 'App::ProcReaper::HasVerbose';
with 'App::ProcReaper::HasLogger';
with 'App::ProcReaper::HasDryRun';
with 'MooseX::Getopt::Dashes';

use Moose::Util::TypeConstraints;
use Carp;
use DateTime;
use DateTime::Duration;
use Proc::ProcessTable;


=head1 TYPES

=cut

subtype 'App::ProcReaper::ArrayRefOfJobs'
    => as 'ArrayRef[App::ProcReaper::Job]'
    => message { "This is not a valid list of jobs." };

subtype 'App::ProcReaper::Predicate' => as 'CodeRef';
subtype 'App::ProcReaper::RegexpRef' => as 'RegexpRef';


=head1 TYPE CONSTRAINTS AND COERCIONS

=cut

coerce 'App::ProcReaper::ArrayRefOfJobs'
    => from 'ArrayRef'
        => via {
             [
               map {
                 App::ProcReaper::Job->new($_)
               } @{$_}
             ]
           };

coerce 'App::ProcReaper::Predicate'
    => from 'Str'
        => via { eval $_ };

coerce 'App::ProcReaper::RegexpRef'
    => from 'Str'
        => via { qr/$_/ };


=head1 Getopt type map

=cut

use MooseX::Getopt::OptionTypeMap;
MooseX::Getopt::OptionTypeMap->add_option_type_to_map( 'App::ProcReaper::Predicate', '=s' );
MooseX::Getopt::OptionTypeMap->add_option_type_to_map( Duration, '=s' );
MooseX::Getopt::OptionTypeMap->add_option_type_to_map( 'App::ProcReaper::RegexpRef', '=s' );


=head1 ATTRIBUTES

=cut

has 'name' => (
    documentation => 'The job name',
    traits => [ 'Getopt' ],
    isa => 'Str',
    is => 'ro',
    coerce => 0,
    required => 1,
    default => 'Default',
);

has 'age' => (
    documentation => 'Kill processes older than age (must be understandable by Time::Duration::Parse)',
    traits => [ 'Getopt' ],
    cmd_aliases => [qw/ a /],
    isa => Duration,
    is => 'ro',
    coerce => 1,
    default => undef,
);

has 'include_cmd' => (
    documentation => 'Do not kill a process unless its cmdline matches this regexp',
    traits => [ 'Getopt' ],
    cmd_aliases => [qw/ c /],
    is => 'ro',
    isa => 'App::ProcReaper::RegexpRef',
    coerce => 1,
    default => undef,
);

has 'exclude_cmd' => (
    documentation => 'Do not kill a process if its cmdline matches this regexp',
    traits => [ 'Getopt' ],
    is => 'ro',
    isa => 'App::ProcReaper::RegexpRef',
    coerce => 1,
    required => 1,
    default => sub { qr/^\b$/ }, # never matches, as the empty string does not contain a word boundary
);

has 'include_uid' => (
    documentation => 'Do not kill a process unless its UID matches this regexp',
    traits => [ 'Getopt' ],
    cmd_aliases => [qw/ u /],
    is => 'ro',
    isa => 'App::ProcReaper::RegexpRef',
    coerce => 1,
    default => undef,
);

has 'exclude_uid' => (
    documentation => 'Do not kill a process if its UID matches this regexp',
    traits => [ 'Getopt' ],
    is => 'ro',
    isa => 'App::ProcReaper::RegexpRef',
    coerce => 1,
    required => 1,
    default => sub { qr/^\b$/ }, # never matches, as the empty string does not contain a word boundary
);

has 'include_predicate' => (
    documentation => 'Do not kill a process unless it satisfies this predicate; this sub is passed a Proc::ProcessTable::Process',
    traits => [ 'Getopt' ],
    cmd_aliases => [qw/ p /],
    is => 'ro',
    isa => 'App::ProcReaper::Predicate',
    coerce => 1,
    default => undef,
);

has 'exclude_predicate' => (
    documentation => 'Do not kill a process if it satisfies this predicate; this sub is passed a Proc::ProcessTable::Process',
    traits => [ 'Getopt' ],
    is => 'ro',
    isa => 'App::ProcReaper::Predicate',
    coerce => 1,
    required => 1,
    default => sub { sub { 0 } },
);

has 'signal' => (
    documentation => 'Send this signal to kill a process',
    traits => [ 'Getopt' ],
    cmd_aliases => [qw/ s /],
    is => 'ro',
    isa => 'Int',
    required => 1,
    default => 15,
);


=head1 CONSTRUCTORS

=head2 around BUILDARGS

If the from_config_file init arg is passed, check every other init
arg's NoConfigFile attribute.

Returns a App::ProcReaper::Job on success,
an error string on failure.

=cut
around BUILDARGS => sub {
    my $orig = shift;
    my $class = shift;
    my %init_args;
    # distinguish between a hash reference and a plain hash
    if (exists $_[0] && ref $_[0] eq 'HASH') {
        %init_args = %{$_[0]};
    }
    else {
        %init_args = @_;
    }

    if (exists $init_args{from_config_file}
        && defined $init_args{from_config_file}
        && $init_args{from_config_file}) {

        my $cfg_file = delete $init_args{from_config_file};
        map {
            if ($class->can($_)) {
                my $attr = $class->meta->get_attribute($_);
                if (defined $attr
                    && $attr->does('App::ProcReaper::Meta::Attribute::Trait::NoConfigFile')) {
                    croak "The forbidden '$_' setting was found in '$cfg_file'.";
                }
            } else {
                croak "An invalid parameter ($_) was found in '$cfg_file'.";
            }
        } keys %init_args;
    }

    return $class->$orig(%init_args);
};


=head2 BUILD

Check options sanity.

=cut
sub BUILD {
    my $self = shift;

    $self->hasEnoughSelectors()
        || $self->fatal(
            2,
            "At least one selector (age, include_cmd, include_uid, include_predicate) must be provided."
        );
}

=head2 newFromConfig

Create, and return, a App::ProcReaper::Job object from the passed
Config::Any file->config item.

=cut
sub newFromConfig {
    my $class = shift;
    my $cfg   = shift; # hashref

    my @cfg_files = keys %{$cfg}; # there's only one, but still...
    my $cfg_file =  $cfg_files[0];
    my %cfg_settings = %{$cfg->{$cfg_file}};
    $cfg_settings{from_config_file} = $cfg_file;

    return App::ProcReaper::Job->new(%cfg_settings);
}

=head2 hasEnoughSelectors

Require at least one of the age or include_* selectors.

=cut
sub hasEnoughSelectors {
    my $self = shift;

    if (defined $self->age
        || defined $self->include_predicate
        || defined $self->include_uid
        || defined $self->include_cmd
    ) {
        return 1;
    }

    return 0;
}


=head1 METHOD MODIFIERS

=cut

=head2 around fatal

Prepend the fatal message with useful information.

=cut
around 'fatal' => sub {
    my $inner = shift;
    my $self  = shift;
    my $code  = shift;
    my @msg   = @_;

    $inner->($self, $code, '(Job ' . $self->name . ') ' . join(' ', @msg));
};

=head1 METHODS

=cut

=head2 run

Do the real work.

=cut
sub run {
    my $self = shift;

    $self->debug("In App::ProcReaper::Job::run for job '" . $self->name . "' (dry_run=" . $self->dry_run . ")");
    $self->killProcesses();
}

=head2 isOldEnough

Does a process satisfy the age selector?
Argument is a Proc::ProcessTable::Process.

=cut
sub isOldEnough {
    my $self = shift;
    my $proc = shift;

    my $proc_start = DateTime->from_epoch(
        epoch => $proc->start,
        time_zone => 'floating'
    );
    my $proc_age   = DateTime->now( time_zone => 'floating' ) - $proc_start;

    if (0 > DateTime::Duration->compare($self->age, $proc_age, $proc_start)) {
        return 1;
    }
    return 0;
}

=head2 isIncluded

Predicate: shall the passed process be included?
Argument is a Proc::ProcessTable::Process.

=cut
sub isIncluded {
    my $self = shift;
    my $proc = shift;

    if (defined $self->include_cmd) {
        my $cmd_re = $self->include_cmd;
        $proc->cmndline =~ m/$cmd_re/ || return 0;
    }
    if (defined $self->include_uid) {
        my $uid_re = $self->include_uid;
        $proc->uid =~ m/$uid_re/ || return 0;
    }
    if (defined $self->age) {
        $self->isOldEnough($proc) || return 0;
    }
    if (defined $self->include_predicate) {
        $self->include_predicate->($proc) || return 0;
    }

    # NB: BUILD checked that at least of on theses selectors was defined
    return 1;
}

=head2 isExcluded

Predicate: shall the passed process be excluded?
Argument is a Proc::ProcessTable::Process.

=cut
sub isExcluded {
    my $self = shift;
    my $proc = shift;

    if (defined $self->exclude_cmd) {
        my $cmd_re = $self->exclude_cmd;
        return 1 if $proc->cmndline =~ m/$cmd_re/;
    }
    if (defined $self->exclude_uid) {
        my $uid_re = $self->exclude_uid;
        return 1 if $proc->uid =~ m/$uid_re/;
    }
    if (defined $self->exclude_predicate) {
        return 1 if $self->exclude_predicate->($proc);
    }

    return 0;
}

=head2 killProcesses

Kill all running process for which the filter function returns
a true value.

=cut
sub killProcesses {
    my $self   = shift;
    my $t      = new Proc::ProcessTable;

    $self->debug("In App::ProcReaper::Job::killProcesses");

    map {
        my $pid = $_->pid;
        $self->info("job '" . $self->name . "': sending signal " . $self->signal
                  . " to " . $_->cmndline . "[$pid] (uid=" . $_->uid . ", gid=" . $_->gid . ')');
        unless ($self->dry_run) {
            $_->kill($self->signal)
                or $self->warn("Could not send signal 15 to process $pid");
        }
    } grep { $self->isIncluded($_) && ! $self->isExcluded($_) } @{ $t->table };
}


=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

no Moose;
__PACKAGE__->meta->make_immutable(inline_constructor => 0);
1; # End of App::ProcReaper::Job
