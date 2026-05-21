!(import! &self (library lib_import))
;; MeTTaTron resolves (library X Y) by walking up from the importing
;; file's directory, so (library PLN lib_pln) finds the repo-root
;; lib_pln.metta directly — no git-import! needed.
!(import! &self (library PLN lib_pln))

;; PLN IMPLICATION TO CLAUSE COMPILATION EXTENSION
;; MeTTaTron-compatible: uses car-atom/cdr-atom for comma detection
;; instead of PeTTa's (cons , $args) destructuring.
(: => (-> Expression Expression Atom Atom))
(= (=> $premise $C $stvImp)
   (progn (cut)
     (let $head (car-atom $premise)
       (if (== $head ,)
           (let $args (cdr-atom $premise)
             (add-atom &self (= $C (Truth_ModusPonens
               (foldl-atom $args (stv 1.0 1.0) Truth_ModusPonens) $stvImp))))
           (add-atom &self (= $C (Truth_ModusPonens $premise $stvImp)))))))

;; PLN QUERY MACRO
;; MeTTaTron-bisimilar to PeTTa's `?`. PeTTa relies on Prolog-style
;; logical variables where `$term` auto-grounds via unification. MeTTaTron
;; uses lexical scoping, so we use collapse-bind to capture per-branch
;; bindings, then superpose over ALL branches to produce each unique
;; grounding independently.
;;
;; `freeze-tuple` constructs the output pair as a frozen (normal-form)
;; tuple so the trampoline won't reduce `(grandfather a c)` in head
;; position to its stv. This is the general MeTTa solution for building
;; data tuples with reducible heads.
(: ? (-> Expression Atom))
(= (? $term)
   (unique-atom
     (collapse
       (chain (collapse-bind (reduce $term)) $pairs
         (let $pair (superpose $pairs)
           (let ($stv $binds) $pair
             (chain (ground-with-bindings $term $binds) $grounded
               (chain (foldl-atom
                        (filter-atom
                          (struct-unique-atom
                            (collapse (reduce (eval $grounded))))
                          $x (== (car-atom $x) stv))
                        (stv 0.5 0.0) Truth_Revision) $evidence
                 ;; PLN-necessary (HE-bisimilar): when the inner fold found
                 ;; NO stv evidence, `$evidence` stays at the initial
                 ;; `(stv 0.5 0.0)`. This happens for queries like
                 ;; `(old b)` where the implication rule's conjunction
                 ;; premise is empty (no valid derivation) — `foldl-atom`
                 ;; over an empty list returns the identity accumulator
                 ;; `(stv 1.0 1.0)`, and `Truth_ModusPonens(identity, stv)`
                 ;; returns `stv`. That "phantom" stv gets accepted by the
                 ;; outer Truth_Revision, producing ghost pairs with
                 ;; confidence 0. PLN's `(stv 0.5 0.0)` outer initial is
                 ;; specifically designed to detect this case via $c==0.
                 (let (stv $s $c) $evidence
                   (if (== $c 0.0)
                       (empty)
                       (freeze-tuple $grounded $evidence)))))))))))


;EXAMPLE:
!(=> (, (father $a $b) (father $b $c)) (grandfather $a $c) (stv 1.0 0.9))
!(=> (, (father $a $b) (mother $b $c)) (grandfather $a $c) (stv 1.0 0.9))
!(=> (grandfather $a $x) (old $a) (stv 1.0 0.9))

(= (father a b) (stv 1.0 0.9))
(= (father b c) (stv 1.0 0.9))

(= (father a y) (stv 1.0 0.9))
(= (mother y c) (stv 0.0 0.9))

!(test (? (grandfather a c))
       (quote (((grandfather a c) (stv 1.0 0.7290000000000001)))))
!(test (? (grandfather $who c))
       (quote (((grandfather a c) (stv 1.0 0.7290000000000001)))))
!(test (? (old $who))
       (quote (((old a) (stv 1.0 0.6561000000000001)))))
