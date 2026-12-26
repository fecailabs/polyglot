package Polyglot::Build;
use strict;
use warnings;

use Polyglot::Payloads;

sub compose {
    my (%arg) = @_;
    my @contexts = @{ $arg{contexts} || [] };
    die "no contexts supplied" unless @contexts;
    my $dialect = $arg{dialect} // 'mysql';
    my @pieces;
    for my $context (@contexts) {
        my @frags = Polyglot::Payloads::fragments($context, $dialect);
        push @pieces, { context => $context, fragments => \@frags, canonical => $frags[0] };
    }
    for my $index (0 .. $#pieces) {
        my $piece = $pieces[$index];
        next if $index == $#pieces;
        next unless $piece->{context} eq 'sql';
        $piece->{canonical} = Polyglot::Payloads::strip_line_comment($piece->{canonical});
    }
    my $has_sql = grep { $_ eq 'sql' } @contexts;
    my $glue = $has_sql ? '/**/' : '%0a';
    my $payload = join $glue, map { $_->{canonical} } @pieces;
    return {
        payload  => $payload,
        pieces   => \@pieces,
        dialect  => $dialect,
        contexts => \@contexts,
    };
}

sub matrix {
    my (%arg) = @_;
    my @out;
    for my $dialect (Polyglot::Payloads::dialects()) {
        push @out, compose(%arg, dialect => $dialect);
    }
    return @out;
}

1;
