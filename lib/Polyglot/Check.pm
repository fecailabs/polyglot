package Polyglot::Check;
use strict;
use warnings;

sub verify {
    my ($payload, $contexts) = @_;
    my %have = map { $_ => 1 } @{ $contexts || [] };
    my @problems;

    my $open = count($payload, '/*');
    my $close = count($payload, '*/');
    push @problems, 'unclosed block comment' if $open > $close;
    push @problems, 'stray block comment close' if $close > $open;

    for my $pair (['{{', '}}'], ['<%', '%>']) {
        my ($marker_open, $marker_close) = @$pair;
        my $marker_open_count = count($payload, $marker_open);
        my $marker_close_count = count($payload, $marker_close);
        push @problems, "unclosed $marker_open" if $marker_open_count > $marker_close_count;
        push @problems, "stray $marker_close" if $marker_close_count > $marker_open_count;
    }

    push @problems, 'unbalanced DOCTYPE brackets' if count($payload, '[') != count($payload, ']');

    unless ($have{ldap} || $have{nosql}) {
        push @problems, 'unbalanced parentheses' if count($payload, '(') != count($payload, ')');
    }

    return @problems;
}

sub count {
    my ($haystack, $needle) = @_;
    my $pos = 0;
    my $total = 0;
    while ((my $found = index($haystack, $needle, $pos)) >= 0) {
        $total++;
        $pos = $found + length $needle;
    }
    return $total;
}

1;
