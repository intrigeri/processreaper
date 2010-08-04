package App::ProcReaper;

=head1 NAME

App::ProcReaper - kill processes based on their age and other criteria

This is the base class extended e.g. by App::ProcReaper::Standalone
and App::ProcReaper::Daemon to build real applications.

=head1 VERSION

=cut

use Moose;
use version; our $VERSION = qv('0.3.4');

use Data::Dumper::Concise;

=head1 SYNOPSIS

Have a look to bin/procreaper for a full-blown real life usage example.

	use App::ProcReaper;
	my $app = App::ProcReaper->new_with_options(age => '3600');
	$app->reap();

=cut

use MooseX::StrictConstructor;
with 'App::ProcReaper::HasChrome';
with 'App::ProcReaper::HasVerbose';
with 'App::ProcReaper::HasDryRun';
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
             . "    procreaper start OPTIONS\n"
             . "    procreaper status\n"
             . "    procreaper restart OPTIONS\n"
             . "    procreaper stop"
             . "standalone mode:\n"
             . "    procreaper OPTIONS\n"
             . "\n"
             . "Run 'procreaper --usage' for detailed usage information.\n",
);

=head1 CONSTRUCTORS

=head2 BUILD

=cut

sub BUILD {
    my $self = shift;

    # propagate the verbose attribute to the chrome object
    $self->chrome->verbose($self->verbose);

    $self->debug(Dumper($self));
}

=head1 METHODS

=cut

=head2 _usage_format

Override MooseX::Getopt::Basic's default format to take care
of the daemon commands.

=cut
sub _usage_format {
    return "usage: %c ( status | restart | stop | start %o )";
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
__PACKAGE__->meta->make_immutable(inline_constructor => 0);
1; # End of App::ProcReaper
