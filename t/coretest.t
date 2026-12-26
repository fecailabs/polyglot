use strict;
use warnings;
use FindBin;
use lib "$FindBin::Bin/../lib";
use Test::More;

use Polyglot::Encode qw(url unurl doubleurl entity unicode_escape backslash casemangle spaces chains);
use Polyglot::Payloads;
use Polyglot::Check;

is url('a b'), 'a%20b', 'url encodes space';
is url("<>'"), '%3C%3E%27', 'url encodes angle brackets and quote';
is unurl(url("<>'")), "<>'", 'url roundtrip';
is doubleurl('a b'), url(url('a b')), 'double url equals two passes';
is entity(q{<'&"}), '&lt;&#39;&amp;&quot;', 'entity escapes markup and quotes';
is unicode_escape('<'), '\u003c', 'unicode escape';
is backslash(q{a;b}), 'a\;b', 'backslash escapes semicolon';
is length(casemangle('payload')), length('payload'), 'case mangle keeps length';
is spaces('a b', 0), 'a%20b', 'space variant percent';
is spaces('a b', 2), 'a+b', 'space variant plus';
ok scalar(chains()) >= 5, 'mutation chains available';

for my $context (Polyglot::Payloads::contexts()) {
    my @frags = Polyglot::Payloads::fragments($context);
    ok @frags >= 5, "context $context has fragments";
}
for my $dialect (Polyglot::Payloads::dialects()) {
    my @frags = Polyglot::Payloads::fragments('sql', $dialect);
    ok @frags >= 6, "dialect $dialect has sql fragments";
}
is Polyglot::Payloads::strip_line_comment("' OR '1'='1'-- "), "' OR '1'='1'", 'strips dashes comment';
is Polyglot::Payloads::strip_line_comment("' OR '1'='1'#"), "' OR '1'='1'", 'strips hash comment';

ok !Polyglot::Check::verify("' OR '1'='1'", ['sql']), 'balanced payload passes';
ok Polyglot::Check::verify('/*unclosed', ['sql']), 'unclosed comment flagged';
ok Polyglot::Check::verify('open*/', ['sql']), 'stray comment close flagged';
ok Polyglot::Check::verify('{{open', ['ssti']), 'unclosed brace flagged';
ok Polyglot::Check::verify(')(unclosed(', ['sql']), 'unbalanced parens flagged';
ok !Polyglot::Check::verify(')(unclosed(', ['ldap']), 'ldap parens exempt';
ok !Polyglot::Check::verify('</svg>', ['xss']), 'plain svg close passes';

done_testing();
