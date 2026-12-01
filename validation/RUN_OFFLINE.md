# Offline reproduction

Use the pinned B16 and B17 installer archives and native 1.13.4 ZIP. Extract each separately. Compile harness/lua_runner.c with cc -O2 and liblua5.4.so.0. Use harness/run_direct_b17.py --root <extracted installer> --native <native source root> --launcher <compiled launcher> --role CURRENT_143_B16 or CANDIDATE_143_B17 --out <new output directory> --jobs 2. Run the same harness for both roles. See bench17_run.sh and supplemental17_run.py for actual additional execution commands; adapt absolute working directory paths before running.

This package is not a full release. Raw statuses are independent of verified source absence and full native route acceptance.
