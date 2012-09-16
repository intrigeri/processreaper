use inc::Module::Install;

name     'App-ProcessReaper';
all_from 'lib/App/ProcessReaper.pm';
author   q{intrigeri <intrigeri@boum.org>};
license  'GPL-3+';

requires (
    'Config::Any' => '0.10',
    'Data::Dumper::Concise' => '1.100',
    'DateTime' => '0',
    'File::Find::Rule' => '0.32',
    'Getopt::Long::Descriptive' => '0.081',
    'Moose' => '0.54',
    'MooseX::Daemonize' => '0.10',
    'MooseX::Declare' => '0.32',
    'MooseX::Getopt' => '0.18',
    'MooseX::StrictConstructor' => '0.06',
    'MooseX::Types::DateTime' => '0.03',
    'MooseX::Types::Path::Class' => '0.04',
    'Proc::ProcessTable' => '0.44',
    'signatures' => '0.05',
    'version' => '0.77',
);

build_requires (
    'Module::Pluggable::Object'	=> '0',
    'Test::More' => '0',
    'Test::Perl::Critic' => '1.01',
);

resources(
    'license',    => 'http://www.gnu.org/licenses/gpl.html',
    'repository', => 'git://gaffer.ptitcanardnoir.org/App-ProcessReaper.git',
);

install_script glob('bin/*');

auto_install;

WriteAll;

