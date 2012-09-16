package Moose::Meta::Attribute::Custom::Trait::NoConfigFile;

=head1 NAME

Moose::Meta::Attribute::Custom::Trait::NoConfigFile - register the
App::ProcessReaper::Meta::Attribute::Trait::NoConfigFile trait.

=cut

=head1 SYNOPSIS

Have a look to App::ProcessReaper::Daemon for an usage example.

=cut

use Moose;

=head1 SUBROUTINES

=cut

=head2 register_implementation

Register the
App::ProcessReaper::Meta::Attribute::Trait::NoConfigFile trait.

=cut
sub register_implementation {
    'App::ProcessReaper::Meta::Attribute::Trait::NoConfigFile'
}


=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

1; # End of Moose::Meta::Attribute::Custom::Trait::NoConfigFile
