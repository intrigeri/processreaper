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
use MooseX::Types::LogLevel  qw(LogLevel);
use MooseX::Getopt::OptionTypeMap;
MooseX::Getopt::OptionTypeMap->add_option_type_to_map( Duration, '=s' );
MooseX::Getopt::OptionTypeMap->add_option_type_to_map( LogLevel, '=s' );
MooseX::Getopt::OptionTypeMap->add_option_type_to_map( CodeRef, '=s' );
MooseX::Getopt::OptionTypeMap->add_option_type_to_map( RegexpRef, '=s' );

use Moose;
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


=head1 CLASS DATA

=cut

my %loglevelToInt = (
    nothing => 0,
    fatal   => 1, error   => 2, warn => 3,
    info    => 4, debug   => 5, trace   => 6,
);

=head2 logLevelToInt

Convert log level from text (nothing - trace) to integer (0-6),
or return undef.

=cut
sub logLevelToInt {
    my $self = shift;
    my $str  = shift;

    if ( exists $loglevelToInt{$str}
             && defined $loglevelToInt{$str} ) {
        return $loglevelToInt{$str};
    }

    return;
}

my @intToLogLevel = qw( nothing fatal error warn info debug trace );

=head2 intToLogLevel

Convert log level from integer (0-6) to text (nothing - trace),
or return undef.

=cut
sub intToLogLevel {
    my $self = shift;
    my $num  = shift;

    if ( exists $intToLogLevel[$num]
             && defined $intToLogLevel[$num] ) {
        return $intToLogLevel[$num];
    }

    return;
}


=head1 ATTRIBUTES

=cut

has 'verbose' => (
   documentation => 'Verbosity and logging level: fatal, error, warn, info, debug, trace',
   traits => [ 'Getopt' ],
   cmd_aliases => [qw/ v log-level /],
   is => 'rw',
   isa => 'LogLevel',
   required => 1,
   default => 'warn',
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

has 'age' => (
    documentation => 'Kill processes older than age (must be understandable by Time::Duration::Parse)',
    traits => [ 'Getopt' ],
    cmd_aliases => [qw/ a /],
    isa => Duration,
    is => 'rw',
    coerce => 1,
    default => undef,
);

has 'include_cmd' => (
    documentation => 'Do not kill a process unless its cmdline matches this regexp',
    traits => [ 'Getopt' ],
    cmd_flag => 'cmd',
    cmd_aliases => [qw/ c /],
    is => 'rw',
    isa => 'RegexpRef',
    coerce => 1,
    default => undef,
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
    default => undef,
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
    default => undef,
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

has 'usage' => (
    traits => [ 'Getopt' ],
    is => 'ro',
    isa => 'Str',
    required => 1,
    default => "daemon mode:\n"
             . "    procreaper start OPTIONS\n"
             . "    procreaper status\n"
             . "    procreaper stop"
             . "standalone mode:\n"
             . "    procreaper OPTIONS\n"
             . "\n"
             . "Run 'procreaper --usage' for detailed usage information.\n",
);


=head1 CONSTRUCTORS

=head2 BUILD

Check options sanity.

=cut
sub BUILD {
    my $self = shift;

    $self->hasEnoughSelectors()
        || $self->error(
            2,
            "At least one of --age, --cmd, --uid and --predicate must be provided.\n\n"
                . $self->usage
            );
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

=head1 METHODS

=cut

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

    my $log_level_num = $self->logLevelToInt($self->verbose);

    if ( defined $log_level_num
         && $log_level_num >= $level ) {
        say($msg);
    }
}

=head2 fatal

Display message if verbose >= 1, then exit.
The first argument is the exit code.

=cut
sub fatal   {
    my $self = shift;
    my $code = shift;

    $self->displayMessage(1, @_);
    exit($code);
}

=head2 error

Display message if verbose >= 2.

=cut
sub error   { my $self = shift; $self->displayMessage(2, @_); }

=head2 warn

Display message if verbose >= 3.

=cut
sub warn { my $self = shift; $self->displayMessage(3, @_); }

=head2 info

Display message if verbose >= 4.

=cut
sub info    { my $self = shift; $self->displayMessage(4, @_); }

=head2 debug

Display message if verbose >= 5.

=cut
sub debug   { my $self = shift; $self->displayMessage(5, @_); }

=head2 trace

Display message if verbose >= 6.

=cut
sub trace   { my $self = shift; $self->displayMessage(6, @_); }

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

    if (defined $self->age) {
        $self->isOldEnough($proc) || return 0;
    }
    if (defined $self->include_predicate) {
        $self->include_predicate->($proc) || return 0;
    }
    if (defined $self->include_cmd) {
        my $cmd_re = $self->include_cmd;
        $proc->cmndline =~ m/$cmd_re/ || return 0;
    }
    if (defined $self->include_uid) {
        my $uid_re = $self->include_uid;
        $proc->cmndline =~ m/$uid_re/ || return 0;
    }

    # NB: BUILD checked that at least of on theses selectors was defined
    return 1;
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
        $self->info("Killing " . $_->cmndline . "[$pid] uid=" . $_->uid . " gid=" . $_->gid);
        unless ($self->dry_run) {
            $_->kill(15)
                or $self->warn("Could not send signal 15 to process $pid");
        }
    } grep { $self->isIncluded($_) && ! $self->isExcluded($_) } @{ $t->table };
}

=head2 _usage_format

Override MooseX::Getopt::Basic's default format to take care
of the daemon commands.

=cut
sub _usage_format {
    return "usage: %c ( status | stop | start %o )";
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
