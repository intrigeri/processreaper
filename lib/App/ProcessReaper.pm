=head1 NAME

App::ProcessReaper - kill processes based on their age and other criteria

This is the base class extended e.g. by App::ProcessReaper::Standalone
and App::ProcessReaper::Daemon to build real applications.

=head1 VERSION

=cut

use MooseX::Declare;
use version; our $VERSION = qv('0.3.4');

class App::ProcessReaper {

use Data::Dumper::Concise;

=head1 SYNOPSIS

Have a look to bin/processreaper for a full-blown real life usage example.

	use App::ProcessReaper;
	my $app = App::ProcessReaper->new_with_options(age => '3600');
	$app->reap();

=cut

use MooseX::StrictConstructor;
with 'App::ProcessReaper::HasChrome';
with 'App::ProcessReaper::HasVerbose';
with 'App::ProcessReaper::HasDryRun';
with 'MooseX::Getopt::Dashes';


=head1 ATTRIBUTES

=cut

has 'usage' => (
    documentation => 'Display usage information',
    traits => [ 'Getopt' ],
    cmd_aliases => [qw/ h ? help /],
    is => 'ro',
    isa => 'Str',
    required => 1,
    default => "daemon mode:\n"
             . "    processreaper start OPTIONS\n"
             . "    processreaper status\n"
             . "    processreaper restart OPTIONS\n"
             . "    processreaper stop"
             . "standalone mode:\n"
             . "    processreaper OPTIONS\n"
             . "\n"
             . "Run 'processreaper --usage' for detailed usage information.\n",
);

=head1 CONSTRUCTORS

=head2 BUILD

Propagate the verbose attribute to the chrome object

=cut

method BUILD {
    $self->chrome->verbose($self->verbose);
}

=head1 METHODS

=cut

=head2 _usage_format

Override MooseX::Getopt::Basic's default format to take care
of the daemon commands.

=cut
method _usage_format {
    return "usage: %c ( status | restart | stop | start %o )";
}

} # end of the class

=head1 AUTHOR

intrigeri, C<< <intrigeri at boum.org> >>

=head1 BUGS

Please report any bugs or feature requests to C<intrigeri at boum.org>.

=head1 SUPPORT

You can find documentation for this module with the perldoc command.

    perldoc App::ProcessReaper

=head1 SEE ALSO

The psmon package on CPAN.

=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.


=cut

no MooseX::Declare;
1; # End of App::ProcessReaper
