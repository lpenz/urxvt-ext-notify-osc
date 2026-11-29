#!/usr/bin/perl

use strict;
use warnings;
use File::Temp qw(tempfile);
use FindBin;
use IPC::Open3;
use Symbol qw(gensym);
use Test::More;

# Keep tmux detection deterministic: baseline is "not inside tmux".
local $ENV{TMUX} = '';

my $source = "$FindBin::Bin/..";
do "$source/notify-osc";
die $@ if $@;

sub run_helper {
    my ($term, @args) = @_;

    local $ENV{TERM} = $term;
    my ($errfh) = tempfile();
    my $infh = gensym;
    my $outfh = gensym;
    my $pid = open3($infh, $outfh, $errfh, 'bash', "$source/urxvt-notify", @args);
    binmode $outfh;
    local $/;
    my $out = <$outfh> // '';
    waitpid($pid, 0);
    my $status = $?;
    seek $errfh, 0, 0;
    my $err = <$errfh> // '';
    close $outfh;
    close $errfh;

    return ($out, $err, $status);
}

my ($out) = run_helper('rxvt-unicode-256color', 'a;b', 'body');
is($out, "\e]777;notify;a\\;b;body\a", 'direct OSC uses real controls and escapes semicolon');

($out) = run_helper('tmux-256color', 'a;b', 'body');
is($out, "\ePtmux;\e\e]777;notify;a\\;b;body\a\e\\", 'tmux passthrough wraps escaped OSC');

{
    local $ENV{TMUX} = '/tmp/tmux-1000/default,1234,0';
    ($out) = run_helper('rxvt-unicode-256color', 'from', 'tmux');
    is(
        $out,
        "\ePtmux;\e\e]777;notify;from;tmux\a\e\\",
        'TMUX forces passthrough when TERM looks like a direct terminal',
        );
}

($out) = run_helper('rxvt-256color', "bad\e]x\a", 'ok');
is($out, "\e]777;notify;bad]x;ok\a", 'control characters are stripped');

($out) = run_helper('rxvt-256color', 'a\b', 'say \; hi');
(my $payload = $out) =~ s/^\e\]777;notify;//;
$payload =~ s/\a\z//;
my ($summary, $body) = main::split_osc($payload);
is($summary, 'a\b', 'backslash in summary round-trips');
is($body, 'say \; hi', 'escaped semicolon in body round-trips');

my ($unsupported, $stderr, $status) = run_helper('dumb', 'summary', 'body');
is($unsupported, '', 'unsupported TERM prints nothing to stdout');
like($stderr, qr/unsupported TERM=dumb/, 'unsupported TERM warns on stderr');
is($status >> 8, 1, 'unsupported TERM exits nonzero');

done_testing();
