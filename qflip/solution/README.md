QFlip
=====

Description
-----------
The player (Q for Quantum because it's based on the PQ Penny Flip Game) challenges Picard to a quantum coin flip. The coin starts heads, $|0\rangle$. Each round, Q applies a unitary $U_1$, Picard either applies his move $R$ or does nothing, Q applies a unitary $U_2$, and the coin is measured. Q wins on heads. Picard's move is secretly chosen when a stage starts from five known rotations $R$. Before each stage he gives you 15 warm-up rounds in which he always applies it. Then you must beat him 32 times in a row for 12 stages.

Solution
--------
Q wins every round exactly when $U_1|0\rangle$ is an eigenvector of $R$ and $U_2 = U_1^\dagger$. $R$ then only adds a global phase, so the coin returns to heads no matter Picard's choice:

$$U_2 R U_1|0\rangle = e^{\mp i\theta/2}\,|0\rangle, \qquad U_2 U_1|0\rangle = |0\rangle$$

The eigenvectors of $R$ are $|\pm\hat n\rangle$, the two states along its axis, so the angle $\theta$ doesn't matter. To find the axis, prepare each candidate's eigenstate $|\hat n_k\rangle$ during warm-up and undo it. If you get any tails, move to the next candidate. The one left is likely correct. Then play that eigenstate for all 32 rounds. If it fails just retry a few times.
