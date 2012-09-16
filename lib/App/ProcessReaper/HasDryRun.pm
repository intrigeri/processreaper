=head1 NAME

App::ProcessReaper::HasDryRun - dry run settings role for App::ProcessReaper

=cut

=head1 SYNOPSIS

Have a look to App::ProcessReaper for a full-blown real life
usage example.

=cut

use MooseX::Declare;

role App::ProcessReaper::HasDryRun with MooseX::Getopt::Dashes {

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
1; # End of App::ProcessReaper::HasDryRun
