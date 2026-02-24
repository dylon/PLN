;; PLN.Init — Pure MeTTa Implementation
;; Replaces the Python grounded PLN.Init with add-atom based translation.
;; Adapted from Translator.metta: trace! → add-atom &self.

;; Helper: build a two-premise inference rule and add it to &self
(= (init-buildlink $P1F $P3F $RF $L1 $L3 $L4 $TV1 $TV3 $TVImp)
   (add-atom &self (= (|- ($L1 $TV1) ($L3 $TV3))
                      ($L4 ($RF (Truth_ModusPonens
                                  (Truth_ModusPonens ($P1F $TV1) ($P3F $TV3))
                                  $TVImp))))))

;; Helper: build a single-premise inference rule and add it to &self
(= (init-buildlink $P1F $RF $L1 $L2 $TV1 $TVImp)
   (add-atom &self (= (|- ($L1 $TV1))
                      ($L2 ($RF (Truth_ModusPonens ($P1F $TV1) $TVImp))))))

;; Translation: dispatch Implications to inference rule generation,
;; non-Implications to STV lookup registration.
;; Single rule — no overlapping patterns. Prevents nondeterministic branching
;; when MeTTaTron fires all matching rules (HE-compatible, no specificity filter).
(= (init-sentence ($top $TV) $Y)
   (case $top
         (((Implication $Link1 $Link2)
           ;; Implication path: generate inference rules via init-buildlink
           (case $Link2
                 (((Implication $Link3 $Link4)
                   (case $Link1
                         (((Not $Link1c) (case $Link3
                               (((Not $Link3c) (case $Link4
                                     (((Not $Link4c) (init-buildlink Truth_Negation Truth_Negation Truth_Negation $Link1c $Link3c $Link4c $TV1 $TV3 $TV))
                                       ($Link4c      (init-buildlink Truth_Negation Truth_Negation Truth_Identity $Link1c $Link3c $Link4c $TV1 $TV3 $TV)))))
                                 ($Link3c      (case $Link4
                                     (((Not $Link4c) (init-buildlink Truth_Negation Truth_Identity Truth_Negation $Link1c $Link3c $Link4c $TV1 $TV3 $TV))
                                       ($Link4c      (init-buildlink Truth_Negation Truth_Identity Truth_Identity $Link1c $Link3c $Link4c $TV1 $TV3 $TV))))))))
                           ($Link1c       (case $Link3
                               (((Not $Link3c) (case $Link4
                                     (((Not $Link4c) (init-buildlink Truth_Identity Truth_Negation Truth_Negation $Link1c $Link3c $Link4c $TV1 $TV3 $TV))
                                       ($Link4c      (init-buildlink Truth_Identity Truth_Negation Truth_Identity $Link1c $Link3c $Link4c $TV1 $TV3 $TV)))))
                                 ($Link3c      (case $Link4
                                     (((Not $Link4c) (init-buildlink Truth_Identity Truth_Identity Truth_Negation $Link1c $Link3c $Link4c $TV1 $TV3 $TV))
                                       ($Link4c      (init-buildlink Truth_Identity Truth_Identity Truth_Identity $Link1c $Link3c $Link4c $TV1 $TV3 $TV)))))))))))
                  ($Else
                   (case $Link1
                         (((Not $Link1c) (case $Link2
                               (((Not $Link2c) (init-buildlink Truth_Negation Truth_Negation $Link1c $Link2c $TV1 $TV))
                               ($Link2c        (init-buildlink Truth_Negation Truth_Identity $Link1c $Link2c $TV1 $TV)))))
                          ($Link1c       (case $Link2
                               (((Not $Link2c) (init-buildlink Truth_Identity Truth_Negation $Link1c $Link2c $TV1 $TV))
                                 ($Link2c      (init-buildlink Truth_Identity Truth_Identity $Link1c $Link2c $TV1 $TV)))))))))))
          ;; Non-Implication path: register STV lookup
          ($C (add-atom &self (= (STV $C) $TV))))))

;; PLN.Init: process all sentences in the knowledge base
;; Note: No bridge rule needed — PLN.Derive uses lowercase `sentence` directly,
;; matching the KB data format.
;;
;; Uses sequential car-atom/cdr-atom recursion instead of superpose/collapse.
;; MeTTaTron's add-atom inside superpose/nondeterministic contexts doesn't persist
;; side effects, so we must process each sentence in a deterministic context.
;; The outer `let` forces evaluation of `$kbExpr` (e.g. `(kbstatic)`) before
;; recursion, since MeTTaTron's car-atom doesn't evaluate its argument.

(= (init-kb-seq ()) PLN.Init.Success)
(= (init-kb-seq $kb)
   (let* (($head (car-atom $kb))
          ($tail (cdr-atom $kb)))
         (let (sentence $atom $ev) $head
              (let $_ (init-sentence $atom $ev)
                   (init-kb-seq $tail)))))

(= (PLN.Init $kbExpr)
   (let $kb $kbExpr
        (init-kb-seq $kb)))
