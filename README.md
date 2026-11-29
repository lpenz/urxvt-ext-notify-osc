# urxvt-ext-notify-osc

[![CI](https://github.com/lpenz/urxvt-ext-notify-osc/actions/workflows/ci.yml/badge.svg)](https://github.com/lpenz/urxvt-ext-notify-osc/actions/workflows/ci.yml)
[![packagecloud](https://img.shields.io/badge/deb-packagecloud.io-844fec.svg)](https://packagecloud.io/app/lpenz/debian/search?q=urxvt-ext-notify-osc)

urxvt-ext-notify-osc is a urxvt OSC extension for desktop
notifications.

In essence, this means that whenever a process prints a string like
the following:

```shell
printf '\e]777;notify;alert user;the tea is ready\a'
```

urxvt creates a desktop notification with *alert user* as
summary and *the tea is ready* as the body. The terminal window also
get its urgency hint set, which makes the window manager call your
attention to it.

This works well even when a remote program in an ssh session prints
the string. There is no dependency on X forwarding.

## Installation

### Manual installation

#### Requirements

- *notify-send* is used to create the notifications. It lives
  in the *libnotify-bin* Debian package.

If *notify-send* is not present, notifications don't work.

#### Installing

Copy the *notify-osc* file to `~/.urxvt/ext`, and put *urxvt-notify*
somewhere in your `PATH` if you want to use the helper described below.

### Debian package

You can find a debian package
in [my packagecloud repository](https://packagecloud.io/lpenz/lpenz).

This option gets the dependencies sorted automatically.

### Enabling

Add *notify-osc* to the list of enabled urxvt extensions in `~/.Xresources`:

```text
URxvt.perl-ext-common: ...,notify-osc
```

Reload the resources after editing that file by running:

```shell
xrdb -merge ~/.Xresources
```

## Sending notifications

The *urxvt-notify* helper sends the OSC sequence for you and escapes its
arguments:

```shell
urxvt-notify 'alert user' 'the tea is ready'
```

If `TMUX` is set, the sequence is always wrapped for tmux passthrough,
even when `TERM` was overridden inside the pane. Otherwise, it emits raw
OSC when `TERM` starts with `rxvt` or `xterm`, and wraps the sequence when
`TERM` starts with `screen` or `tmux`. On modern tmux, passthrough may
need to be enabled with `set -g allow-passthrough on`. Other `TERM`
values produce a warning and a non-zero exit status.
