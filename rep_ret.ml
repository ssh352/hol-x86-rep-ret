(* Self-contained model extension. Load after the pinned x86/proofs/base.ml.
   An explicit assumption about the target architecture, implemented with
   x86_execute RET. The refinement theorem checks the relation to ordinary
   C3 at the following byte. Nothing in the stock decoder is patched. *)
(* Only F3 C3 at RIP selects the two-byte near return. *)
let x86_rep = new_definition
 `x86_rep s s' <=>
    if bytes_loaded s (read RIP s) [word 243;word 195]
    then (RIP := word_add (read RIP s) (word 2) ,, x86_execute RET) s s'
    else x86 s s'`;;
let rep_at = prove
 (`!s. bytes_loaded s (read RIP s) [word 243;word 195] ==>
    !s'. (x86_rep s s' <=>
      (RIP := word_add (read RIP s) (word 2) ,, x86_execute RET) s s')`,
  SIMP_TAC[x86_rep]);;
let ordinary_at = prove
 (`!s pc b tail. bytes_loaded s pc (CONS b tail) /\ ~(b = word 243)
   ==> read RIP s = pc ==> !s'. (x86_rep s s' <=> x86 s s')`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN DISCH_TAC THEN
  SUBGOAL_THEN `~bytes_loaded s pc [word 243;word 195]` ASSUME_TAC THENL
   [DISCH_TAC THEN
    RULE_ASSUM_TAC (ONCE_REWRITE_RULE[GSYM APPEND_SING]) THEN
    RULE_ASSUM_TAC (REWRITE_RULE[bytes_loaded_append]) THEN
    MP_TAC (ISPECL [`s:x86state`;`pc:int64`;`[b:byte]`;`[word 243:byte]`] bytes_loaded_unique) THEN
    ASM_REWRITE_TAC[LENGTH;CONS_11];
    ASM_REWRITE_TAC[x86_rep]]);;
let c3 = new_definition `single_ret = [word 195:byte]`;;
let ce = X86_MK_EXEC_RULE c3;;
let c3dec = REWRITE_RULE[c3] (option_get (snd ce).(0));;
let crule = prove
 (`!s pc. bytes_loaded s (word pc) [word 195] /\ read RIP s = word pc ==>
   !s'. (x86 s s' <=> (RIP := word(pc+1) ,, x86_execute RET) s s')`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN GEN_TAC THEN
  MP_TAC (MATCH_MP c3dec (ASSUME `bytes_loaded s (word pc) [word 195]`)) THEN
  REWRITE_TAC [x86] THEN ASM_REWRITE_TAC[GSYM WORD_ADD] THEN
  MESON_TAC[PAIR_EQ;x86_decode_unique]);;
let refinement = prove
 (`!s pc. bytes_loaded s (word pc) [word 243; word 195] /\ read RIP s = word pc ==>
   !s'. (x86_rep s s' <=> x86 (write RIP (word(pc+1)) s) s')`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN GEN_TAC THEN ASM_REWRITE_TAC[x86_rep;GSYM WORD_ADD] THEN
  MP_TAC (SPECL [`write RIP (word(pc+1)) s`;`pc+1`] crule) THEN
  ANTS_TAC THENL
   [FIRST_ASSUM(fun th -> if is_eq(concl th) then failwith "skip" else MP_TAC th) THEN
    GEN_REWRITE_TAC (LAND_CONV o RAND_CONV) [GSYM APPEND_SING] THEN
    REWRITE_TAC[bytes_loaded_append;LENGTH;GSYM WORD_ADD;ADD_CLAUSES;bytes_loaded] THEN
    CONV_TAC(DEPTH_CONV COMPONENT_READ_OVER_WRITE_CONV) THEN SIMP_TAC[ARITH_RULE `SUC n = n + 1`];
    DISCH_THEN(fun th -> REWRITE_TAC[th]) THEN
    REWRITE_TAC[GSYM ADD_ASSOC; ARITH_RULE `1 + 1 = 2`;seq;assign;UNWIND_THM1] THEN
    CONV_TAC(DEPTH_CONV COMPONENT_WRITE_OVER_WRITE_CONV) THEN REWRITE_TAC[]]);;
