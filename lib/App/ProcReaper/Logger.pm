package App::ProcReaper::Logger;

=head1 NAME

App::ProcReaper::Logger - logging role for applications based on
App::ProcReaper

=cut

=head1 SYNOPSIS

Have a look to App::ProcReaper, App::ProcReaper::Standalone and
App::ProcReaper::Daemon for full-blown real life usage examples.

=cut

use Moose;
use MooseX::StrictConstructor;
with 'App::ProcReaper::HasVerbose';

use feature qw/say/;
use Sys::Syslog qw(:standard :macros);


=head1 CLASS DATA

=cut

my %loglevelToInt = (
    nothing => 0,
    fatal   => 1, error   => 2, warn => 3,
    info    => 4, debug   => 5
);

my @intToLogLevel = qw( nothing fatal error warn info debug );

=head1 ATTRIBUTES

=cut

has 'syslog' => (
    is       => 'rw',
    isa      => 'Bool',
    required => 1,
    default  => 0,
);

has 'facility' => (
    is       => 'rw',
    isa      => 'Str',
    required => 0,
    default  => LOG_DAEMON,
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

    if ( exists $loglevelToInt{$str} && defined $loglevelToInt{$str} ) {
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

    if ( exists $intToLogLevel[$num] && defined $intToLogLevel[$num] ) {
        return $intToLogLevel[$num];
    }

    return;
}

=head2 displayMessage

=cut
sub displayMessage {
    my $self = shift;
    my %args = @_;

    my $level  = ( exists $args{level}  && defined $args{level} )  ? $args{level}  : 4;
    my $msg    = ( exists $args{msg}    && defined $args{msg} )    ? $args{msg}    : "Empty message";

    my $log_level_num = $self->logLevelToInt($self->verbose);
    if ( defined $log_level_num && $log_level_num >= $level ) {
        if ( $self->syslog ) {
            $self->logMessage($level, $msg);
        }
        else {
            say($msg);
        }
    }

    return;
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
        Sys::Syslog::openlog('procreaper', 'ndelay,pid', $self->facility);
        Sys::Syslog::syslog($level_str, $msg);
        Sys::Syslog::closelog;
    }

    return;
}

=head2 fatal

Display message if verbose >= 1, then exit.
The first argument is the exit code.

=cut
sub fatal   {
    my $self = shift;
    my $code = shift;

    $self->displayMessage(level => 1, msg => "@_");
    exit($code);
}

=head2 error

Display message if verbose >= 2.

=cut
sub error   { my $self = shift; $self->displayMessage(level => 2, msg => "@_"); }

=head2 warn

Display message if verbose >= 3.

=cut
sub warn    { my $self = shift; $self->displayMessage(level => 3, msg => "@_"); }

=head2 info

Display message if verbose >= 4.

=cut
sub info    { my $self = shift; $self->displayMessage(level => 4, msg => "@_"); }

=head2 debug

Display message if verbose >= 5.

=cut
sub debug   { my $self = shift; $self->displayMessage(level => 5, msg => "@_"); }


=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

no Moose;
__PACKAGE__->meta->make_immutable(inline_constructor => 0);
1; # End of App::ProcReaper::Logger
