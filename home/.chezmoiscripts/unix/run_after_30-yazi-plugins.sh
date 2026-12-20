#!/usr/bin/env bash

export GIT_TERMINAL_PROMPT=0

if ! command -v ya >/dev/null 2>&1; then
  echo 'warning: ya not found; install Yazi and run: ya pkg install'
elif ! ya pkg install; then
  echo 'warning: Yazi plugin installation failed; resolve the error and retry: ya pkg install'
  echo 'Existing plugin directories may contain local changes; back them up before moving them aside.'
fi
