#!/bin/bash
set -e
cd /tmp/b17
while ! grep -q 'COMPLETED' direct_b16/RUN_METADATA_143.json || ! grep -q 'COMPLETED' direct_b17/RUN_METADATA_143.json; do sleep 2; done
base=/mnt/data/MODPACK_HOTFIX146_27_SMARTFAMILY_NEXT68.1_R9_SMM_143_FIX_B16_FULL_INSTALL.zip
cand=/mnt/data/MODPACK_HOTFIX146_27_SMARTFAMILY_NEXT68.1_R9_SMM_143_FIX_B17_FULL_INSTALL.zip
native=/mnt/data/Darktide-Source-Code-1.13.4.zip
python bench17/compare_offline.py --current-b16 "$base" --candidate "$cand" --native "$native" --out benchmarks17 --bench-only
python bench17/run_scope_benchmarks.py --current-b16 "$base" --candidate "$cand" --native "$native" --out benchmarks17/scope
python bench17/compare_offline.py --current-b16 "$base" --candidate "$cand" --native "$native" --out benchmarks17 --equal-work-only
