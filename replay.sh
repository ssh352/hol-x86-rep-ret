#!/bin/bash
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d "/tmp/rep-ret.XXXXXXXX")
echo "Working directory $work"
cd "$work"
if [[ -n "${UPSTREAM_ARCHIVES:-}" ]]; then
  cp "$UPSTREAM_ARCHIVES"/{hol,s2n}.tar.gz .
else
  curl -fsSL --retry 2 https://codeload.github.com/awslabs/s2n-bignum/tar.gz/aa59eba476b9f08fd1f09b6db5ede656f2f48eb0 -o s2n.tar.gz
  curl -fsSL --retry 2 https://codeload.github.com/jrh13/hol-light/tar.gz/a4e3638841f84c246c7fd58f092f1f2734a0514d -o hol.tar.gz
fi
shasum -a 256 -c "$src/archives.sha256"
for dep in hol s2n; do
  mkdir "$dep"
  tar -xzf "$dep.tar.gz" --strip-components=1 -C "$dep"
done
grep -qx 'HOLLIGHT_COMMIT=a4e3638841f84c246c7fd58f092f1f2734a0514d' s2n/tools/hol-light-version.env
export HOLLIGHT_DIR="$work/hol"
export OCAMLRUNPARAM=l=100000000
ocamlc -version
camlp5 -v
(cd hol && HOLLIGHT_USE_MODULE=1 make) >hol-build.log 2>&1
echo 'open Hol_lib;; open Hol_loader;; open X86_base;;' >x86_trial.ml
cat "$src/rep_ret.ml" >>x86_trial.ml
cat >>x86_trial.ml <<'EOF'
let checked th =
  if hyp th <> [] then failwith "Unexpected open hypotheses";
  print_endline (string_of_thm th);;
List.iter checked [x86_rep; rep_at; ordinary_at; crule; refinement];;
Hol_lib.check_axioms ();;
print_endline "REP_RET_DONE";;
EOF
echo 'needs "x86/proofs/base.ml";;' >x86_init.ml
(cd s2n && ocaml "$HOLLIGHT_DIR/inline_load.ml" "$work/x86_init.ml" "$work/x86_base.ml") >inline.log 2>&1
pp=$("$HOLLIGHT_DIR/hol.sh" -pp)
for module in x86_base x86_trial; do
  ocamlopt.opt -linscan -pp "$pp" -I "$HOLLIGHT_DIR" -I +unix -I "$work" -c "$module.ml" >"$module.build.log" 2>&1
done
ocamlfind ocamlopt -package zarith,unix -linkpkg -I "$HOLLIGHT_DIR" hol_lib.cmxa x86_base.cmx x86_trial.cmx -o x86_trial.native
./x86_trial.native >x86.log 2>&1
grep -qx REP_RET_DONE x86.log
tail -20 x86.log
