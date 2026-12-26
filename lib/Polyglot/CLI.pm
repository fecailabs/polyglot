package Polyglot::CLI;
use strict;
use warnings;

use Getopt::Long qw(GetOptionsFromArray);
use JSON::PP;
use Polyglot::Encode qw(mutate);
use Polyglot::Payloads;
use Polyglot::Build;
use Polyglot::Check;

my $usage = <<'USAGE';
polyglot - polyglot injection payload composer

usage:
  polyglot contexts
  polyglot dialects
  polyglot fragments -c sql -d postgres [--json]
  polyglot build -c sql,xss [-d mssql] [--matrix] [--json]
  polyglot mutate -p payload [-l level] [--seed n] [--json]
  polyglot check -p payload [-c sql,xss] [--json]
  polyglot help
  polyglot version
USAGE

sub run {
    my ($argv, $writer) = @_;
    $writer //= sub { print @_ };
    my $command = shift @$argv // 'help';

    if ($command eq 'help')     { $writer->($usage); return 0 }
    if ($command eq 'version')  { $writer->("polyglot $Polyglot::VERSION\n"); return 0 }
    if ($command eq 'contexts') { $writer->("$_\n") for Polyglot::Payloads::contexts(); return 0 }
    if ($command eq 'dialects') { $writer->("$_\n") for Polyglot::Payloads::dialects(); return 0 }

    if ($command eq 'fragments') {
        my ($opt, $code) = parse_options($argv, ['contexts|c=s', 'dialect|d=s', 'json']);
        return $code if $code;
        $opt->{contexts} //= 'sql';
        my @rows;
        for my $context (split /,/, $opt->{contexts}) {
            my @frags = eval { Polyglot::Payloads::fragments($context, $opt->{dialect}) };
            if (!@frags || $@) {
                $writer->("unknown context or dialect: $context\n");
                return 2;
            }
            push @rows, { context => $context, dialect => $opt->{dialect} // 'mysql', fragments => \@frags };
        }
        if ($opt->{json}) {
            $writer->(JSON::PP->new->canonical->pretty->encode(\@rows));
        } else {
            for my $row (@rows) {
                $writer->("$row->{context}\n");
                $writer->("  $_\n") for @{ $row->{fragments} };
            }
        }
        return 0;
    }

    if ($command eq 'build') {
        my ($opt, $code) = parse_options($argv, ['contexts|c=s', 'dialect|d=s', 'matrix', 'json']);
        return $code if $code;
        my @contexts = split /,/, ($opt->{contexts} // 'sql,xss');
        my @results = $opt->{matrix}
            ? Polyglot::Build::matrix(contexts => \@contexts, dialect => $opt->{dialect})
            : (Polyglot::Build::compose(contexts => \@contexts, dialect => $opt->{dialect}));
        if ($opt->{json}) {
            $writer->(JSON::PP->new->canonical->pretty->encode(\@results));
        } else {
            for my $result (@results) {
                $writer->("dialect $result->{dialect}\n");
                $writer->("  $result->{payload}\n");
            }
        }
        return 0;
    }

    if ($command eq 'mutate') {
        my ($opt, $code) = parse_options($argv, ['payload|p=s', 'file|f=s', 'level|l=i', 'seed=i', 'json']);
        return $code if $code;
        my $payload = payload_for($opt, $writer);
        return 2 unless defined $payload;
        my $level = $opt->{level} // 1;
        my $seed = $opt->{seed} // 1;
        my @variants = mutate($payload, $level, $seed);
        if ($opt->{json}) {
            $writer->(JSON::PP->new->canonical->pretty->encode({
                payload  => $payload,
                level    => $level,
                seed     => $seed,
                variants => \@variants,
            }));
        } else {
            my $n = 0;
            $writer->(sprintf("%3d %s\n", ++$n, $_)) for @variants;
        }
        return 0;
    }

    if ($command eq 'check') {
        my ($opt, $code) = parse_options($argv, ['payload|p=s', 'file|f=s', 'contexts|c=s', 'json']);
        return $code if $code;
        my $payload = payload_for($opt, $writer);
        return 2 unless defined $payload;
        my @contexts = split /,/, ($opt->{contexts} // 'sql');
        my @problems = Polyglot::Check::verify($payload, \@contexts);
        if ($opt->{json}) {
            $writer->(JSON::PP->new->canonical->pretty->encode({
                ok       => @problems ? 0 : 1,
                problems => \@problems,
                payload  => $payload,
            }));
        } elsif (@problems) {
            $writer->("$_\n") for @problems;
        } else {
            $writer->("ok\n");
        }
        return @problems ? 1 : 0;
    }

    $writer->("unknown command: $command\n$usage");
    return 2;
}

sub parse_options {
    my ($argv, $specs) = @_;
    my %opt;
    my $ok = eval {
        GetOptionsFromArray($argv, \%opt, @$specs);
        1;
    };
    return ({}, 2) unless $ok;
    return (\%opt, 0);
}

sub payload_for {
    my ($opt, $writer) = @_;
    return $opt->{payload} if defined $opt->{payload};
    if (defined $opt->{file}) {
        open my $fh, '<', $opt->{file} or do { $writer->("read $opt->{file}: $!\n"); return undef };
        local $/;
        my $data = <$fh>;
        close $fh;
        chomp $data if defined $data;
        return $data;
    }
    $writer->("no payload given (-p or -f)\n");
    return undef;
}

1;
