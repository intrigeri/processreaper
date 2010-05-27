package App::ProcReaper;

=head1 NAME

App::ProcReaper - kill processes based on their age and other criteria

This is the base class extended e.g. by App::ProcReaper::Standalone
and App::ProcReaper::Daemon to build real applications.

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

use MooseX::Types::LogLevel  qw(LogLevel);
use MooseX::Getopt::OptionTypeMap;
MooseX::Getopt::OptionTypeMap->add_option_type_to_map( LogLevel, '=s' );

use Moose;
with 'MooseX::Getopt::Dashes';

use feature qw/say/;


=head1 CLASS DATA

=cut

my %loglevelToInt = (
    nothing => 0,
    fatal   => 1, error   => 2, warn => 3,
    info    => 4, debug   => 5, trace   => 6,
);

my @intToLogLevel = qw( nothing fatal error warn info debug trace );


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


=head1 METHODS

=cut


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
