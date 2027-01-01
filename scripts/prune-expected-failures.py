#!/usr/bin/env python3
"""Prune expected-failures.txt: remove cases that now pass."""
passing = set(line.strip() for line in open('/tmp/passing-all.txt') if line.strip())
lines = open('Tests/Conformance/expected-failures.txt').read().split('\n')
kept = []
removed = 0
for line in lines:
    if not line.strip():
        continue
    key = line.split('\t')[0]
    if key in passing:
        removed += 1
        continue
    kept.append(line)
with open('Tests/Conformance/expected-failures.txt', 'w') as f:
    f.write('\n'.join(kept) + '\n')
print(f'removed {removed} passing cases, kept {len(kept)}')