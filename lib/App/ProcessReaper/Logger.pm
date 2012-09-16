=head1 NAME

App::ProcessReaper::Logger - logging role for applications based on
App::ProcessReaper

=cut

=head1 SYNOPSIS

Have a look to App::ProcessReaper, App::ProcessReaper::Standalone and
App::ProcessReaper::Daemon for full-blown real life usage examples.

=cut

use MooseX::Declare;
use MooseX::StrictConstructor;

class App::ProcessReaper::Logger {

with 'App::ProcessReaper::HasVerbose';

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
method logLevelToInt (Str $str) {
    if ( exists $loglevelToInt{$str} && defined $loglevelToInt{$str} ) {
        return $loglevelToInt{$str};
    }

    return;
}

=head2 intToLogLevel

Convert log level from integer (0-6) to text (nothing - trace),
or return undef.

=cut
method intToLogLevel (Int $num) {
    if ( exists $intToLogLevel[$num] && defined $intToLogLevel[$num] ) {
        return $intToLogLevel[$num];
    }

    return;
}

=head2 displayMessage

=cut
method displayMessage (Int :$level = 4, Str :$msg = "Empty message") {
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
method logMessage (Int $level_num, Str $msg) {
    my $level_str = $self->intToLogLevel($level_num);

    if ( defined $level_str ) {
        Sys::Syslog::openlog('processreaper', 'ndelay,pid', $self->facility);
        Sys::Syslog::syslog($level_str, $msg);
        Sys::Syslog::closelog;
    }

    return;
}

=head2 fatal

Display message if verbose >= 1, then exit.
The first argument is the exit code.

=cut
method fatal (Int $code)   {
    $self->displayMessage(level => 1, msg => "@_");
    exit($code);
}

=head2 error

Display message if verbose >= 2.

=cut
method error   { shift; $self->displayMessage(level => 2, msg => "@_"); }

=head2 warn

Display message if verbose >= 3.

=cut
method warn    { shift; $self->displayMessage(level => 3, msg => "@_"); }

=head2 info

Display message if verbose >= 4.

=cut
method info    { shift; $self->displayMessage(level => 4, msg => "@_"); }

=head2 debug

Display message if verbose >= 5.

=cut
method debug   { shift; $self->displayMessage(level => 5, msg => "@_"); }


=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

} # end of the class

no MooseX::Declare;
1; # End of App::ProcessReaper::Logger
