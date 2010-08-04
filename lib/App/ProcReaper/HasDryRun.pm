=head1 NAME

App::ProcReaper::HasDryRun - dry run settings role for App::ProcReaper

=cut

=head1 SYNOPSIS

Have a look to App::ProcReaper for a full-blown real life
usage example.

=cut

use MooseX::Declare;

role App::ProcReaper::HasDryRun with MooseX::Getopt::Dashes {

    has 'dry_run' => (
        documentation => 'Display what would be done, but do not act',
        traits => [ 'Getopt' ],
        cmd_aliases => [qw/ t /],
        is => 'rw',
        isa => 'Bool',
        default => 0,
        required => 1,
    );

}


=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

no MooseX::Declare;
1; # End of App::ProcReaper::HasDryRun
