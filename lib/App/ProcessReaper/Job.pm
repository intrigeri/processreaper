=head1 NAME

App::ProcessReaper::Job - an App::ProcessReaper job

=cut

=head1 SYNOPSIS

Have a look to App::ProcessReaper::Standalone and App::ProcessReaper::Daemon
for full-blown real life usage examples.

=cut

use MooseX::Declare;

class App::ProcessReaper::Job {

with 'App::ProcessReaper::HasChrome';
with 'App::ProcessReaper::HasDryRun';
with 'MooseX::Getopt::Dashes';

use MooseX::Types::DateTimeX qw(Duration);
use Moose::Util::TypeConstraints;
use Carp;
use DateTime;
use DateTime::Duration;
use Proc::ProcessTable;
use signatures;

=head1 TYPES

=cut

subtype 'App::ProcessReaper::ArrayRefOfJobs'
    => as 'ArrayRef[App::ProcessReaper::Job]'
    => message { "This is not a valid list of jobs." };

subtype 'App::ProcessReaper::Predicate' => as 'CodeRef';
subtype 'App::ProcessReaper::RegexpRef' => as 'RegexpRef';


=head1 TYPE CONSTRAINTS AND COERCIONS

=cut

coerce 'App::ProcessReaper::ArrayRefOfJobs'
    => from 'ArrayRef'
        => via {
             [
               map {
                 App::ProcessReaper::Job->new($_)
               } @{$_}
             ]
           };

coerce 'App::ProcessReaper::Predicate'
    => from 'Str'
        => via { eval $_ };

coerce 'App::ProcessReaper::RegexpRef'
    => from 'Str'
        => via { qr/$_/ };


=head1 Getopt type map

=cut

use MooseX::Getopt::OptionTypeMap;
MooseX::Getopt::OptionTypeMap->add_option_type_to_map( 'App::ProcessReaper::Predicate', '=s' );
MooseX::Getopt::OptionTypeMap->add_option_type_to_map( Duration, '=s' );
MooseX::Getopt::OptionTypeMap->add_option_type_to_map( 'App::ProcessReaper::RegexpRef', '=s' );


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
    isa => 'App::ProcessReaper::RegexpRef',
    coerce => 1,
    default => undef,
);

has 'exclude_cmd' => (
    documentation => 'Do not kill a process if its cmdline matches this regexp',
    traits => [ 'Getopt' ],
    is => 'ro',
    isa => 'App::ProcessReaper::RegexpRef',
    coerce => 1,
    required => 1,
    default => sub { qr/^\b$/ }, # never matches, as the empty string does not contain a word boundary
);

has 'include_uid' => (
    documentation => 'Do not kill a process unless its UID matches this regexp',
    traits => [ 'Getopt' ],
    cmd_aliases => [qw/ u /],
    is => 'ro',
    isa => 'App::ProcessReaper::RegexpRef',
    coerce => 1,
    default => undef,
);

has 'exclude_uid' => (
    documentation => 'Do not kill a process if its UID matches this regexp',
    traits => [ 'Getopt' ],
    is => 'ro',
    isa => 'App::ProcessReaper::RegexpRef',
    coerce => 1,
    required => 1,
    default => sub { qr/^\b$/ }, # never matches, as the empty string does not contain a word boundary
);

has 'include_predicate' => (
    documentation => 'Do not kill a process unless it satisfies this predicate; this sub is passed a Proc::ProcessTable::Process',
    traits => [ 'Getopt' ],
    cmd_aliases => [qw/ p /],
    is => 'ro',
    isa => 'App::ProcessReaper::Predicate',
    coerce => 1,
    default => undef,
);

has 'exclude_predicate' => (
    documentation => 'Do not kill a process if it satisfies this predicate; this sub is passed a Proc::ProcessTable::Process',
    traits => [ 'Getopt' ],
    is => 'ro',
    isa => 'App::ProcessReaper::Predicate',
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


=head2 BUILD

Check options sanity.

=cut
method BUILD {
    $self->hasEnoughSelectors()
        || $self->fatal(
            2,
            "At least one selector (age, include_cmd, include_uid, include_predicate) must be provided."
        );
}

=head2 newFromConfig

Create, and return, a App::ProcessReaper::Job object from the passed
Config::Any file->config item.

Check every init arg's NoConfigFile attribute.

=cut
sub newFromConfig ($class, $chrome, $cfg) {
    my @cfg_files = keys %{$cfg}; # there's only one, but still...
    my $cfg_file =  $cfg_files[0];
    my %cfg_settings = %{$cfg->{$cfg_file}};

    map {
        if ($class->can($_)) {
            my $attr = $class->meta->get_attribute($_);
            if (defined $attr
                && $attr->does('App::ProcessReaper::Meta::Attribute::Trait::NoConfigFile')) {
                croak "The forbidden '$_' setting was found in '$cfg_file'.";
            }
        } else {
            croak "An invalid parameter ($_) was found in '$cfg_file'.";
        }
    } keys %cfg_settings;

    return $class->new(chrome => $chrome, %cfg_settings);
}

=head2 hasEnoughSelectors

Require at least one of the age or include_* selectors.

=cut
method hasEnoughSelectors {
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
around fatal (Int $code) {
    shift; shift; shift; # remove $orig, $self and $code from @_
    $orig->($self, $code, '(Job ' . $self->name . ') ' . join(' ', @_));
}

=head1 METHODS

=cut

=head2 run

Do the real work.

=cut
method run {
    $self->debug("In App::ProcessReaper::Job::run for job '" . $self->name . "' (dry_run=" . $self->dry_run . ")");
    $self->killProcesses();
}

=head2 isOldEnough

Does a process satisfy the age selector?
Argument is a Proc::ProcessTable::Process.

=cut
method isOldEnough ($proc) {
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
method isIncluded ($proc) {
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
method isExcluded ($proc) {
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
method killProcesses {
    my $t      = new Proc::ProcessTable;

    $self->debug("In App::ProcessReaper::Job::killProcesses");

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

} # end of the class

=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

no MooseX::Declare;
1; # End of App::ProcessReaper::Job
