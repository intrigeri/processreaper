package MooseX::Types::LogLevel;

=head1 NAME

MooseX::Types::LogLevel - LogLevel type for Moose

=cut

use Moose::Util::TypeConstraints;

my @loglevels = qw( nothing fatal error warn info debug );

enum 'LogLevel' => @loglevels;

coerce 'LogLevel'
    => from 'Int'
    => via {
        if ( exists $loglevels[$_] && defined $loglevels[$_] ) {
            $loglevels[$_]
        }
    };


=head1 COPYRIGHT

Copyright 2010 intrigeri <intrigeri@boum.org>

Licensed under the GNU GPL version 3 or any later version.

=cut

no Moose::Util::TypeConstraints;
1;
