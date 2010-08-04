=head1 NAME

App::ProcReaper::HasVerbose - verbosity role for App::ProcReaper

=cut

=head1 SYNOPSIS

Have a look to App::ProcReaper for a full-blown real life
usage example.

=cut

use MooseX::Declare;

role App::ProcReaper::HasVerbose with MooseX::Getopt::Dashes {

    use MooseX::Types::LogLevel  qw(LogLevel);
    use MooseX::Getopt::OptionTypeMap;
    MooseX::Getopt::OptionTypeMap->add_option_type_to_map( 'LogLevel', '=s' );

    has 'verbose' => (
        documentation => 'Verbosity: fatal, error, warn, info, debug, trace',
        traits => [ 'Getopt' ],
        cmd_aliases => [qw/ v /],
        is => 'rw',
        isa => 'LogLevel',
        required => 1,
        default => 'info',
    );
}


=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

no MooseX::Declare;
1; # End of App::ProcReaper::HasVerbose
