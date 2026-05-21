!(import! &self (library lib_import))
;; MeTTaTron resolves (library X Y) by walking up from the importing
;; file's directory, so (library PLN lib_pln) finds the repo-root
;; lib_pln.metta directly — no git-import! needed.
!(import! &self (library PLN lib_pln))

(= (STV A) (stv 0.5 0.9))
(= (STV B) (stv 0.25 0.9))
(= (STV C) (stv 0.25 0.9))
(= (STV D) (stv 0.5 0.9))

(= (kb)
   ((Sentence ((Inheritance A B) (stv 0.25 0.9)) (1))
    (Sentence ((Inheritance A C) (stv 0.25 0.9)) (2))
    (Sentence ((Inheritance B D) (stv 0.5 0.9)) (3))
    (Sentence ((Inheritance C D) (stv 0.5 0.9)) (4))
   ))

!(test (PLN.Query (kb) (Inheritance A D) 100 30 100)
       ((stv 0.125 0.30429942952553224) (1 2 3 4)))
