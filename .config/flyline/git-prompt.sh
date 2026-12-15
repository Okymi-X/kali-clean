#!/bin/bash
# robbyrussell-style git segment for the Flyline prompt: git:(branch) and a
# yellow mark when the tree is dirty. Printed by a Flyline async widget.
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
b=$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null) || exit 0
printf '\033[34mgit:(\033[31m%s\033[34m)\033[0m' "$b"
git status --porcelain 2>/dev/null | grep -q . && printf ' \033[33m✗\033[0m'
