package Polyglot::Encode;
use strict;
use warnings;

use Exporter 'import';
our @EXPORT_OK = qw(url unurl doubleurl entity unicode_escape backslash casemangle spaces quoteswap chains mutate);

sub url {
    my ($text) = @_;
    $text =~ s/([^A-Za-z0-9\-_.~])/sprintf('%%%02X', ord($1))/ge;
    return $text;
}

sub unurl {
    my ($text) = @_;
    $text =~ s/%([0-9A-Fa-f]{2})/chr(hex($1))/ge;
    return $text;
}

sub doubleurl {
    return url(url($_[0]));
}

my %entity = (
    '&' => '&amp;',
    '<' => '&lt;',
    '>' => '&gt;',
    '"' => '&quot;',
    "'" => '&#39;',
    '`' => '&#96;',
);

sub entity {
    my ($text) = @_;
    $text =~ s/([&<>"'`])/$entity{$1}/g;
    return $text;
}

sub unicode_escape {
    my ($text) = @_;
    return join '', map { sprintf('\u%04x', ord $_) } split //, $text;
}

my %escape = (
    '\\' => '\\\\',
    '"'  => '\\"',
    "'"  => "\\'",
    '`'  => '\\`',
    ';'  => '\\;',
    '|'  => '\\|',
    '$'  => '\\$',
    '&'  => '\\&',
);

sub backslash {
    my ($text) = @_;
    $text =~ s/([\\;"'`|\$&])/$escape{$1}/g;
    return $text;
}

sub casemangle {
    my ($text) = @_;
    my $index = 0;
    return join '', map { $index++ % 2 ? uc : lc } split //, $text;
}

my @space_variants = ('%20', '%09', '+', '/**/', '%0a');

sub spaces {
    my ($text, $which) = @_;
    my $token = $space_variants[$which % @space_variants];
    $text =~ s/ /$token/g;
    return $text;
}

my @quote_targets = ("'", '"', '`');

sub quoteswap {
    my ($text, $which) = @_;
    my $target = $quote_targets[$which % @quote_targets];
    $text =~ s/'/$target/g;
    return $text;
}

my @chains = qw(url doubleurl entity unicode casemangle spaces quoteswap backslash);

sub chains { return @chains; }

sub lcg_new {
    my ($seed) = @_;
    my $state = $seed % 2147483647;
    $state = 1 if $state == 0;
    return { state => $state };
}

sub lcg_next {
    my ($rng) = @_;
    $rng->{state} = ($rng->{state} * 48271) % 2147483647;
    return $rng->{state};
}

sub lcg_pick {
    my ($rng, $list) = @_;
    return $list->[lcg_next($rng) % @$list];
}

sub mutate {
    my ($payload, $level, $seed) = @_;
    $level = 3 if $level > 3;
    $level = 1 if $level < 1;
    my $rounds = $level >= 3 ? 10 : $level == 2 ? 6 : 4;
    my $rng = lcg_new($seed // 1);
    my @out;
    for my $round (1 .. $rounds) {
        my $text = $payload;
        for (1 .. $level) {
            my $chain = lcg_pick($rng, \@chains);
            if    ($chain eq 'url')        { $text = url($text) }
            elsif ($chain eq 'doubleurl')  { $text = doubleurl($text) }
            elsif ($chain eq 'entity')     { $text = entity($text) }
            elsif ($chain eq 'unicode')    { $text = unicode_escape($text) }
            elsif ($chain eq 'casemangle') { $text = casemangle($text) }
            elsif ($chain eq 'spaces')     { $text = spaces($text, lcg_next($rng)) }
            elsif ($chain eq 'quoteswap')  { $text = quoteswap($text, lcg_next($rng)) }
            elsif ($chain eq 'backslash')  { $text = backslash($text) }
        }
        push @out, $text;
    }
    my %seen;
    return grep { !$seen{$_}++ } @out;
}

1;
