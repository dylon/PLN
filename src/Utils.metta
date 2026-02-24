; MeTTa standard lib extension
;Maximum of 2 numbers
;(: (max (-> Number Number Number)))
;(= (max $1 $2)
;   (if (> $1 $2) $1 $2))

;Minimum of 2 numbers
;(: (min (-> Number Number Number)))
;(= (min $1 $2)
;   (if (< $1 $2) $1 $2))

;Clamp result into range
;(: (clamp (-> Number Number Number Number)))
(= (clamp $v $min $max)
   (min $max (max $v $min)))

;Concat tuples — recursive car/cdr/cons approach
;(MeTTaTron's superpose doesn't evaluate nested superpose calls,
; so the original collapse+superpose version doesn't work.)
(= (TupleConcat () $B) $B)
(= (TupleConcat $A $B)
   (let* (($head (car-atom $A))
          ($tail (cdr-atom $A))
          ($rest (TupleConcat $tail $B)))
         (cons-atom $head $rest)))

;Count size of tuple
(= (TupleCount $tuple)
   (if (== $tuple ()) 0 (+ 1 (TupleCount (cdr-atom $tuple)))))

;Shortcut for and with 5 args
(= (and5 $0 $1 $2 $3 $4)
   (and $0 (and $1 (and $2 (and $3 $4)))))

;Shortcut for min with 5 args
(= (min5 $0 $1 $2 $3 $4)
   (min $0 (min $1 (min $2 (min $3 $4)))))

;Exclude division by 0
(= (/safe $A $B)
   (if (> $B 0.0)
       (/ $A $B)
       (empty)))

;Negate (1 minus)
(= (negate $arg)
   (- 1.0 $arg))

;Invert (1 over)
(= (invert $arg)
   (/safe 1.0 $arg))

;Test case
(= (Test $Is $Should)
   ((Is: $Is) (Should: $Should) (Passed: (== $Is $Should))))

; InsertionSort helper: insert element x into sorted list L
; Uses let to evaluate TupleConcat/InsertSorted before passing to cons-atom
(= (InsertSorted $x $L)
   (if (== $L ())
       ($x)
       (let* (($head (car-atom $L))
              ($tail (cdr-atom $L)))
             (if (< $x $head)
                 (let $rest (TupleConcat ($head) $tail)
                      (cons-atom $x $rest))
                 (let $sorted (InsertSorted $x $tail)
                      (cons-atom $head $sorted))))))

; InsertionSort main
(= (InsertionSort $L $Ret)
   (if (== $L ())
       $Ret
       (let* (($x (car-atom $L))
              ($rest (cdr-atom $L))
              ($newRet (InsertSorted $x $Ret)))
             (InsertionSort $rest $newRet))))

;Exclude item from tuple — recursive car/cdr/cons approach
(= (Without () $a) ())
(= (Without $Tuple $a)
   (let* (($head (car-atom $Tuple))
          ($tail (cdr-atom $Tuple)))
         (if (== $head $a)
             (Without $tail $a)
             (let $rest (Without $tail $a)
                  (cons-atom $head $rest)))))

;Whether a is an element of the tuple — recursive scan
;Note: Must use capitalized True/False (Bool type) for if-compatibility.
;Lowercase true/false are symbol atoms, not booleans in MeTTaTron.
(= (ElementOf $a ()) False)
(= (ElementOf $a $Tuple)
   (let* (($head (car-atom $Tuple))
          ($tail (cdr-atom $Tuple)))
         (if (== $a $head) True (ElementOf $a $tail))))

;Fast but TODO use efficient native handling once available: https://github.com/trueagi-io/metta-morph/pull/27
(= (Unique $L $Ret)
   (if (== $L ())
       $Ret
       (let* (($x (car-atom $L))
              ($rest (cdr-atom $L)))
             (if (ElementOf $x $Ret)
                 (Unique $rest $Ret)
                 (let $newRet (TupleConcat ($x) $Ret)
                      (Unique $rest $newRet))))))

;; Safe STV lookup with default prior for unregistered concepts.
;; Default (stv 1.0 0.0) = maximum entropy prior ("no information").
(= (STV-or-default $C)
   (if-reducible (STV $C)
      (STV $C)
      (stv 1.0 0.0)))
