;Whether evidence was just counted once — recursive scan approach
;(MeTTaTron's superpose doesn't evaluate nested superpose calls,
; and MeTTaTron returns lowercase true/false from ==.)
;Note: Must use capitalized True/False (Bool type) for if-compatibility.
;Lowercase true/false are symbol atoms, not booleans in MeTTaTron.
(= (stamp-has-common $x ()) False)
(= (stamp-has-common $x $Ev2)
   (let* (($head (car-atom $Ev2))
          ($tail (cdr-atom $Ev2)))
         (if (== $x $head) True (stamp-has-common $x $tail))))

(= (StampDisjoint () $Ev2) True)
(= (StampDisjoint $Ev1 $Ev2)
   (let* (($head (car-atom $Ev1))
          ($tail (cdr-atom $Ev1)))
         (if (stamp-has-common $head $Ev2)
             False
             (StampDisjoint $tail $Ev2))))

;retrieve the best candidate (PQ functionality)
(= (BestCandidate $evaluateCandidateFunction $bestCandidate $tuple)
   (if (== $tuple ())
       $bestCandidate
       (let* (($head (car-atom $tuple))
              ($tail (cdr-atom $tuple)))
             (if (> ($evaluateCandidateFunction $head)
                    ($evaluateCandidateFunction $bestCandidate))
                 (BestCandidate $evaluateCandidateFunction $head $tail)
                 (BestCandidate $evaluateCandidateFunction $bestCandidate $tail)))))

;candidate evaluation based on priority
(= (PriorityRank (sentence ($x (stv $f $c)) $Ev1)) $c)
(= (PriorityRank ()) -99999.0)

;candidate elimination based on negated priority
(= (PriorityRankNeg (sentence ($x (stv $f $c)) $Ev1)) (- $c))
(= (PriorityRankNeg ()) -99999.0)

;Return limited-sized version of $L (bounded PQ functionality)
(= (LimitSize $L $size)
   (if (< (TupleCount $L) $size)
       $L
       (let $lowestPriorityItem (BestCandidate PriorityRankNeg () $L)
            (LimitSize (Without $L $lowestPriorityItem) $size))))

;Priority-queue based task ranking deriver with belief buffer
;; Note: The let* wrapper forces evaluation of $TasksExpr/$BeliefsExpr.
;; MeTTaTron's superpose doesn't evaluate its argument (unlike MeTTa HE),
;; so we need explicit evaluation via let* before superposing.
(= (PLN.Derive $TasksExpr $BeliefsExpr $steps $maxsteps $taskqueuesize $beliefqueuesize)
   (let* (($Tasks $TasksExpr)
          ($Beliefs $BeliefsExpr))
         (if (or (> $steps $maxsteps) (== $Tasks ()))
             ($Tasks $Beliefs)
             (let (sentence $x $Ev1) (BestCandidate PriorityRank () $Tasks)
                  (let $derivations
                       (collapse (superpose ((let* (((sentence $y $Ev2) (superpose $Beliefs))
                                                    ($mergedStamp (TupleConcat $Ev1 $Ev2))
                                                    ($stamp (InsertionSort $mergedStamp ())))
                                                   (if (StampDisjoint $Ev1 $Ev2)
                                                       (case (superpose ((|- $x $y)
                                                                         (|- $y $x)))
                                                             ((($T $TVexpr) (let $TV $TVexpr (sentence ($T $TV) $stamp))))) (empty)))
                                             ;; Guard: filter out unreduced (|- arg) which is a 2-element
                                             ;; S-expr that accidentally matches ($T3 $TV3) with $T3 = |-
                                             (case (|- $x) ((($T3 $TV3expr) (if (not (== $T3 |-))
                                                                               (let $TV3 $TV3expr (sentence ($T3 $TV3) $Ev1))
                                                                               (empty))))))))
                       ;; Force evaluation of each intermediate step via let*.
                       ;; MeTTaTron's lazy evaluation passes user-defined function
                       ;; calls unevaluated when nested as arguments — car-atom/cdr-atom
                       ;; would operate on the raw S-expression structure instead of
                       ;; the computed tuple.
                       (trace! (SELECTED $steps (sentence $x $Ev1) (DERIVED $derivations))
                               (let* (($mergedTasks (TupleConcat $Tasks $derivations))
                                      ($uniqueTasks (Unique $mergedTasks ()))
                                      ($prunedTasks (Without $uniqueTasks (sentence $x $Ev1)))
                                      ($newTasks (LimitSize $prunedTasks $taskqueuesize))
                                      ($mergedBeliefs (TupleConcat $Beliefs $derivations))
                                      ($uniqueBeliefs (Unique $mergedBeliefs ()))
                                      ($newBeliefs (LimitSize $uniqueBeliefs $beliefqueuesize))
                                      ($nextStep (+ $steps 1)))
                                     (PLN.Derive $newTasks $newBeliefs $nextStep $maxsteps $taskqueuesize $beliefqueuesize))))))))


(= (PLN.Derive $Tasks $Beliefs $maxsteps $taskqueuesize $beliefqueuesize)
   (PLN.Derive $Tasks $Beliefs 1 $maxsteps $taskqueuesize $beliefqueuesize))

(= (PLN.Derive $Tasks $Beliefs $maxsteps)
   (PLN.Derive $Tasks $Beliefs $maxsteps (PLN.Config.TaskQueueSize) (PLN.Config.BeliefQueueSize)))

(= (PLN.Derive $Tasks $Beliefs)
   (PLN.Derive $Tasks $Beliefs (PLN.Config.MaxSteps)))

;Candidate evaluation based on confidence
(= (ConfidenceRank ((stv $f $c) $Ev)) $c)
(= (ConfidenceRank ()) 0)

;Pose a question of a certain term to the system on some knowledge base
(= (PLN.Query $Tasks $Beliefs $term $maxsteps $taskqueuesize $beliefqueuesize)
   (BestCandidate ConfidenceRank () (collapse (let ($TasksRet $BeliefsRet) (PLN.Derive $Tasks $Beliefs $maxsteps $taskqueuesize $beliefqueuesize)
                                                   (case (superpose $BeliefsRet)
                                                         (((sentence ($Term $TV) $Ev) (case (== $Term $term)
                                                                                            ((True ($TV $Ev)))))))))))

(= (PLN.Query $kb $term $maxsteps $taskqueuesize $beliefqueuesize)
   (PLN.Query $kb $kb $term $maxsteps $taskqueuesize $beliefqueuesize))

(= (PLN.Query $kb $term $maxsteps)
   (PLN.Query $kb $term $maxsteps (PLN.Config.TaskQueueSize) (PLN.Config.BeliefQueueSize))) ;default space bound

(= (PLN.Query $kb $term)
   (PLN.Query $kb $term (PLN.Config.MaxSteps))) ;default steps bound
