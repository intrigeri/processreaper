package App::ProcReaper;

use MooseX::Types::DateTimeX qw(Duration);
use MooseX::Getopt::OptionTypeMap;
MooseX::Getopt::OptionTypeMap->add_option_type_to_map( Duration, '=s' );

use Moose;
with 'MooseX::Getopt::Dashes';


=head1 NAME

App::ProcReaper - kills processes based on their age and other criteria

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

=head1 ATTRIBUTES

=head2 verbose

=cut
has 'verbose' => (
   documentation => 'Set verbosity level to N (0-6)',
   traits => [ 'Getopt' ],
   is => 'rw',
   isa => 'Int',
   required => 1,
   default => 0,
);

=head2 age

=cut
has 'age' => (
    documentation => 'Kill processes older than age (must be understandable by Time::Duration::Parse)',
    traits => [ 'Getopt' ],
    isa => Duration,
    is => 'rw',
    coerce => 1,
    required => 1,
);

=head1 METHODS

=head2 reap

Do the real work.

=cut
sub reap {
    my $self = shift;

    warn "Not implemented yet";
}

=head1 AUTHOR

intrigeri, C<< <intrigeri at boum.org> >>

=head1 BUGS

Please report any bugs or feature requests to C<bug-app-procreaper at rt.cpan.org>, or through
the web interface at L<http://rt.cpan.org/NoAuth/ReportBug.html?Queue=App-ProcReaper>.  I will be notified, and then you'll
automatically be notified of progress on your bug as I make changes.

=head1 SUPPORT

You can find documentation for this module with the perldoc command.

    perldoc App::ProcReaper


You can also look for information at:

=over 4

=item * RT: CPAN's request tracker

L<http://rt.cpan.org/NoAuth/Bugs.html?Dist=App-ProcReaper>

=item * AnnoCPAN: Annotated CPAN documentation

L<http://annocpan.org/dist/App-ProcReaper>

=item * CPAN Ratings

L<http://cpanratings.perl.org/d/App-ProcReaper>

=item * Search CPAN

L<http://search.cpan.org/dist/App-ProcReaper/>

=back


=head1 LICENSE AND COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or higher.


=cut

no Moose;
1; # End of App::ProcReaper
