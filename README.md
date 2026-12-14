# HOL Light model for x86-64 F3 C3

[rep_ret.ml](rep_ret.ml) defines a step relation on top of the s2n-bignum x86 model. Load it after `x86/proofs/base.ml`. The upstream decoder and instruction semantics remain unchanged.

For bytes `f3 c3` at RIP, the extension advances RIP by two and uses the existing near-return operation. Every other byte sequence follows the original step relation. The checked theorem `refinement` equates the extended step at the prefix with the stock step starting at the following `c3` in the same state with RIP advanced by one.

The two-byte interpretation is a **model choice**. [AMD’s optimization guide, section 6.2](https://www.applied-mathematics.net/miniSSEL1BLAS/AMD_optimization.pdf#page=152) documents this encoding for the processors it covers. The theorem checks the model relation. It gives no independent guarantee about a particular CPU, timing, prediction or exception behavior.

## Check the proof

Use an initialized opam installation, a fresh switch name, a C build environment, Bash, make, curl, tar and shasum.

~~~sh
shasum -a 256 -c SHA256SUMS
opam switch import proof.export --switch=hol-rep-ret
eval "$(opam env --switch=hol-rep-ret --set-switch)"
bash replay.sh
~~~

[replay.sh](replay.sh) pins s2n-bignum at `aa59eba476b9f08fd1f09b6db5ede656f2f48eb0` and HOL Light at `a4e3638841f84c246c7fd58f092f1f2734a0514d`. It checks both archive hashes, builds in a temporary directory, checks closed theorems and runs `Hol_lib.check_axioms`. Success requires exit status zero and `REP_RET_DONE`. The complete transcript is in `x86.log` in the temporary directory. Set `UPSTREAM_ARCHIVES` to an absolute directory with the pinned `hol.tar.gz` and `s2n.tar.gz` for offline replay.

The package contains no application binaries, function slices or project-specific proofs.

A clean standalone build produced the [checked statements](theorems.txt) included here.
