#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
for mode in -Ot -Os; do
    ./beb18 "$mode" < tests/pointers.prg > "$tmp/out"
    # Four indirect calls in main and one through a parameter.
    test "$(grep -c '^ ..CALL expr$' "$tmp/out")" -eq 5
    grep -q '^ ..CALL invoke$' "$tmp/out"
    grep -q 'DB A.0(Ladd1 SHR 1),A.1(Ladd1 SHR 1)' "$tmp/out"
    for expr in '1++' '++(p+1)' 'p++=3' '(p+1)=2' '++p++' '&(p+1)' 'p()--'; do
        if printf 'main() { auto p; %s; }\n' "$expr" |
            ./beb18 "$mode" > "$tmp/out" 2> "$tmp/err"; then
            echo "accepted invalid lvalue: $expr" >&2
            exit 1
        fi
        grep -q 'modifiable lvalue required' "$tmp/err"
    done
    for source in examples/*.prg; do
        cpp -Iexamples "$source" > "$tmp/pre"
        sed '/^#/d' "$tmp/pre" | ./beb18 "$mode" > "$tmp/out"
    done
done
echo 'Expression regressions passed'
