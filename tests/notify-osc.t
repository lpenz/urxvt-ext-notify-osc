#!/usr/bin/perl

use strict;
use warnings;
use FindBin;
use Test::More;

my $source = "$FindBin::Bin/..";
do "$source/notify-osc";
die $@ if $@;

{
    package MockTerm;

    sub new {
        my ($class, $debug) = @_;
        return bless {
            debug    => $debug,
            exec     => [],
            urgency  => [],
            resource => [],
        }, $class;
    }

    sub x_resource_boolean {
        my ($self, $name) = @_;
        push @{ $self->{resource} }, $name;
        return $self->{debug};
    }

    sub exec_async {
        my ($self, @args) = @_;
        push @{ $self->{exec} }, \@args;
    }

    sub set_urgency {
        my ($self, $value) = @_;
        push @{ $self->{urgency} }, $value;
    }
}

sub new_term {
    my ($debug) = @_;
    my $term = MockTerm->new($debug // 0);
    main::on_start($term);
    return $term;
}

my $term = new_term(0);
is_deeply($term->{resource}, ['notify.debug'], 'reads debug resource at startup');
is($term->{notify_debug}, 0, 'caches debug flag');

is(main::on_osc_seq_perl($term, 'other;payload', ''), undef, 'ignores other prefixes');
is(scalar @{ $term->{exec} }, 0, 'no notification for other prefixes');

is(main::on_osc_seq_perl($term, 'notify;summary;body', ''), 1, 'handles notify prefix');
is_deeply($term->{exec}->[-1], ['notify-send', '--', 'summary', 'body'], 'passes summary and body after --');
is_deeply($term->{urgency}, [1], 'sets urgency hint');

main::on_osc_seq_perl($term, 'notify;-u critical;body', '');
is_deeply($term->{exec}->[-1], ['notify-send', '--', '-u critical', 'body'], 'treats leading-dash summary as data');

main::on_osc_seq_perl($term, 'notify;a\;b;c;d', '');
is_deeply($term->{exec}->[-1], ['notify-send', '--', 'a;b', 'c;d'], 'unescapes semicolons and keeps later ones in body');

is_deeply([main::split_osc("a\\\\;b;c")], ['a\\', 'b;c'], 'doubled backslash becomes literal backslash before separator');
is_deeply([main::split_osc("a\\\\\\;b;c")], ['a\;b', 'c'], 'escaped backslash and semicolon round-trip');
is_deeply([main::split_osc('a\\')], ['a\\'], 'trailing backslash is preserved');

main::on_osc_seq_perl($term, "notify; \e Summary \a ; body\x7f here ", '');
is_deeply($term->{exec}->[-1], ['notify-send', '--', 'Summary', 'body here'], 'strips control characters and trims fields');

my $count_before = scalar @{ $term->{exec} };
main::on_osc_seq_perl($term, 'notify;;body', '');
is(scalar @{ $term->{exec} }, $count_before, 'ignores empty summary');

my @warnings;
{
    local $SIG{__WARN__} = sub { push @warnings, @_ };
    my $debug_term = new_term(1);
    main::on_osc_seq_perl($debug_term, 'notify;hello;world', '');
}
is(scalar @warnings, 1, 'debug flag from resource enables one warning');
like($warnings[0], qr/\[notify-osc\] exec: notify-send -- hello world/, 'debug warning contains the command');

done_testing();
