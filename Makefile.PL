use inc::Module::Install;

name     'App-ProcReaper';
all_from 'lib/App/ProcReaper.pm';
author   q{intrigeri <intrigeri@boum.org>};
license  'GPL v3 or higher';

requires (
    'DateTime' => '0',
    'File::Basename' => '0',
    'Getopt::Long' => '0',
    'Moose' => '0.54',
    'MooseX::Getopt' => '0.18',
    'MooseX::Types::DateTime' => '0.03',
    'Pod::Usage' => '0',
    'Proc::ProcessTable' => '0.44',
);

build_requires (
    'Module::Pluggable::Object'	=> '0',
    'Test::More' => '0',
    'Test::Perl::Critic' => '1.01',
);

resources(
    'license',    => 'http://www.gnu.org/licenses/gpl.html',
    'repository', => 'git://gaffer.ptitcanardnoir.org/App-ProcReaper.git',
);

install_script glob('bin/*');

auto_install;

WriteAll;

