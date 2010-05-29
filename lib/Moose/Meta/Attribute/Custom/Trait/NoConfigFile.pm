package Moose::Meta::Attribute::Custom::Trait::NoConfigFile;

sub register_implementation {
    'App::ProcReaper::Meta::Attribute::Trait::NoConfigFile'
}

1; # End of Moose::Meta::Attribute::Custom::Trait::NoConfigFile
