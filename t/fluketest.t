use strict;
use warnings;
use FindBin;
use lib "$FindBin::Bin/../lib";
use Test::More;
use JSON::PP;

use Polyglot::Encode qw(mutate);
use Polyglot::Build;
use Polyglot::Check;
use Polyglot::CLI;

my @first = mutate("1' OR <b>& x", 2, 42);
my @second = mutate("1' OR <b>& x", 2, 42);
is_deeply \@first, \@second, 'mutate deterministic';
ok @first >= 3, 'mutate returns variants';
ok grep({ $_ ne "1' OR <b>& x" } @first), 'variants differ from input';

my $result = Polyglot::Build::compose(contexts => ['sql', 'xss'], dialect => 'postgres');
like $result->{payload}, qr/OR '1'='1'/, 'sql piece present';
like $result->{payload}, qr/<script>/, 'xss piece present';
unlike $result->{payload}, qr/-- \/\*\*/, 'trailing line comment stripped before glue';
my @problems = Polyglot::Check::verify($result->{payload}, ['sql', 'xss']);
ok !@problems, 'composed payload passes checks' or diag join '; ', @problems;

my @matrix = Polyglot::Build::matrix(contexts => ['sql']);
is scalar @matrix, 5, 'matrix covers five dialects';

my $buffer;
my $code = Polyglot::CLI::run(['build', '-c', 'sql,xss', '--json'], sub { $buffer .= $_[0] });
is $code, 0, 'build exits clean';
my $data = decode_json($buffer);
ok ref $data eq 'ARRAY', 'build json is a list';
ok length $data->[0]{payload}, 'build json payload present';

$buffer = '';
$code = Polyglot::CLI::run(['check', '-p', '/*unclosed'], sub { $buffer .= $_[0] });
is $code, 1, 'check flags problems with exit 1';
like $buffer, qr/unclosed/, 'check reports problem';

$buffer = '';
$code = Polyglot::CLI::run(['mutate', '-p', "1' OR '1'='1", '-l', 2, '--seed', 7, '--json'], sub { $buffer .= $_[0] });
is $code, 0, 'mutate exits clean';
my $mutate_data = decode_json($buffer);
ok @{ $mutate_data->{variants} } >= 3, 'mutate json variants';

$buffer = '';
$code = Polyglot::CLI::run(['fragments', '-c', 'sql', '-d', 'mssql', '--json'], sub { $buffer .= $_[0] });
is $code, 0, 'fragments exits clean';
my $frag_data = decode_json($buffer);
like $frag_data->[0]{fragments}[0], qr/1'='1/, 'fragments json has payloads';

$buffer = '';
$code = Polyglot::CLI::run(['contexts'], sub { $buffer .= $_[0] });
is $code, 0, 'contexts exits clean';
like $buffer, qr/sql/, 'contexts lists sql';

$code = Polyglot::CLI::run(['nope'], sub { });
is $code, 2, 'unknown command exits 2';

done_testing();
