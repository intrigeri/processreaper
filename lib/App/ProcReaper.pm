package App::ProcReaper;

=head1 NAME

App::ProcReaper - kill processes based on their age and other criteria

=head1 VERSION

Version 0.01

=cut

our $VERSION = '0.01';


=head1 SYNOPSIS

Have a look to bin/procreaper for a full-blown real life usage example.

	use App::ProcReaper;
	my $app = App::ProcReaper->new_with_options(age => '3600');
	$app->reap();

=cut

use MooseX::Types::DateTimeX qw(Duration);
use MooseX::Getopt::OptionTypeMap;
MooseX::Getopt::OptionTypeMap->add_option_type_to_map( Duration, '=s' );
MooseX::Getopt::OptionTypeMap->add_option_type_to_map( CodeRef, '=s' );
MooseX::Getopt::OptionTypeMap->add_option_type_to_map( RegexpRef, '=s' );

use Moose;
with 'MooseX::Daemonize';
with 'MooseX::Getopt::Dashes';

use Moose::Util::TypeConstraints;
use feature qw/say/;
use DateTime;
use DateTime::Duration;
use Proc::ProcessTable;


=head1 TYPE CONSTRAINTS

=cut
coerce 'CodeRef'
    => from 'Str'
        => via { eval $_ };

coerce 'RegexpRef'
    => from 'Str'
        => via { qr/$_/ };


=head1 ATTRIBUTES

=cut

# FIXME:
# - use MooseX::Log::Log4perl
# - use standard syslog loglevels
# - validate accepted loglevels
has 'verbose' => (
   documentation => 'Set verbosity level to N (0-4)',
   traits => [ 'Getopt' ],
   cmd_aliases => [qw/ v /],
   is => 'rw',
   isa => 'Int',
   required => 1,
   default => 3,
);

# FIXME:
# - require at least one of the include_* selectors instead of age
# - when the stop command is called, no such selector is needed
# - the package description will then need to be updated accordingly.
has 'age' => (
    documentation => 'Kill processes older than age (must be understandable by Time::Duration::Parse)',
    traits => [ 'Getopt' ],
    cmd_aliases => [qw/ a /],
    isa => Duration,
    is => 'rw',
    coerce => 1,
    required => 1,
);

has 'dry_run' => (
    documentation => 'Display what would be done, but do not act',
    traits => [ 'Getopt' ],
    cmd_aliases => [qw/ t /],
    is => 'rw',
    isa => 'Bool',
    default => 1,
    required => 1,
);

has 'include_cmd' => (
    documentation => 'Do not kill a process unless its cmdline matches this regexp',
    traits => [ 'Getopt' ],
    cmd_flag => 'cmd',
    cmd_aliases => [qw/ c /],
    is => 'rw',
    isa => 'RegexpRef',
    coerce => 1,
    required => 1,
    default => sub { qr/.*/ },
);

has 'exclude_cmd' => (
    documentation => 'Do not kill a process if its cmdline matches this regexp',
    traits => [ 'Getopt' ],
    is => 'rw',
    isa => 'RegexpRef',
    coerce => 1,
    required => 1,
    default => sub { qr/^\b$/ }, # never matches, as the empty string does not contain a word boundary
);

has 'include_uid' => (
    documentation => 'Do not kill a process unless its UID matches this regexp',
    traits => [ 'Getopt' ],
    cmd_flag => 'uid',
    cmd_aliases => [qw/ u /],
    is => 'rw',
    isa => 'RegexpRef',
    coerce => 1,
    required => 1,
    default => sub { qr/.*/ },
);

has 'exclude_uid' => (
    documentation => 'Do not kill a process if its UID matches this regexp',
    traits => [ 'Getopt' ],
    is => 'rw',
    isa => 'RegexpRef',
    coerce => 1,
    required => 1,
    default => sub { qr/^\b$/ }, # never matches, as the empty string does not contain a word boundary
);

has 'include_predicate' => (
    documentation => 'Do not kill a process unless it satisfies this predicate',
    traits => [ 'Getopt' ],
    cmd_flag => 'predicate',
    cmd_aliases => [qw/ p /],
    is => 'rw',
    isa => 'CodeRef',
    coerce => 1,
    required => 1,
    default => sub { sub { 1 } },
);

has 'exclude_predicate' => (
    documentation => 'Do not kill a process if it satisfies this predicate',
    traits => [ 'Getopt' ],
    is => 'rw',
    isa => 'CodeRef',
    coerce => 1,
    required => 1,
    default => sub { sub { 0 } },
);

# FIXME: prevent this attribute from being set on the command line,
# unless run in daemon mode.
has 'delay' => (
    documentation => 'When run in daemon mode, wait as much time between each pass (must be understandable by Time::Duration::Parse)',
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

=head2 reap

Do the real work.

=cut
sub reap {
    my $self = shift;

    $self->killProcesses();
}

=head2 displayMessage

=cut
sub displayMessage {
    my $self = shift;
    my $level = shift;
    my ($msg) = @_;
    if ($self->verbose >= $level) {
        say($msg);
    }
}

=head2 error

Display message if verbose >= 1, then exit.
The first argument is the exit code.

=cut
sub error   {
    my $self = shift;
    my $code = shift;

    $self->displayMessage(1, @_);
    exit($code);
}

=head2 warning

Display message if verbose >= 2.

=cut
sub warning { my $self = shift; $self->displayMessage(2, @_); }

=head2 info

Display message if verbose >= 3.

=cut
sub info    { my $self = shift; $self->displayMessage(3, @_); }

=head2 debug

Display message if verbose >= 4.

=cut
sub debug   { my $self = shift; $self->displayMessage(4, @_); }

=head2 isOldEnough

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

=cut
sub isIncluded {
    my $self = shift;
    my $proc = shift;

    my $cmd_re = $self->include_cmd;
    my $uid_re = $self->include_uid;

    $self->include_predicate->($proc)
        && $proc->cmndline =~ m/$cmd_re/
        && $proc->uid =~ m/$uid_re/;
}

=head2 isExcluded

Predicate: shall the passed process be excluded?

=cut
sub isExcluded {
    my $self = shift;
    my $proc = shift;

    my $cmd_re = $self->exclude_cmd;
    my $uid_re = $self->exclude_uid;

    $self->exclude_predicate->($proc)
        || $proc->cmndline =~ m/$cmd_re/
        || $proc->uid =~ m/$uid_re/;
}

=head2 killProcesses

Kill all running process for which the filter function returns
a true value.

=cut
sub killProcesses {
    my $self   = shift;
    my $t      = new Proc::ProcessTable;
    map {
        my $pid = $_->pid;
        $self->info("Killing " . $pid);
        unless ($self->dry_run) {
            $_->kill(15)
                or $self->warning("Could not send signal 15 to process $pid");
        }
    } grep { $self->isOldEnough($_) && $self->isIncluded($_) && ! $self->isExcluded($_) } @{ $t->table };
}

=head1 AUTHOR

intrigeri, C<< <intrigeri at boum.org> >>

=head1 BUGS

Please report any bugs or feature requests to C<intrigeri at boum.org>.

=head1 SUPPORT

You can find documentation for this module with the perldoc command.

    perldoc App::ProcReaper

=head1 SEE ALSO

The psmon package on CPAN.

=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.


=cut

no Moose;
1; # End of App::ProcReaper
