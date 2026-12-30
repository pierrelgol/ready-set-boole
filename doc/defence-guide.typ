#import "style.typ": *
#show: document-style.with(
  title: "Ready, Set, Boole! Defence guide",
  subtitle: "One section per exercise: what is asked, what to type, the code, and what to say",
  text-size: 10.4pt,
  heading-numbering: none,
)

= Before the evaluation

#terminal(```
$ zig version
0.17.1
$ zig build test && zig build -Doptimize=safe
$ ls zig-out/bin
ex00 ex01 ex02 ex03 ex04 ex05 ex06 ex07 ex08 ex09 ex10 ex11 ready-set-boole
```)

Run the commands below from `zig-out/bin`. Without arguments, a program runs built-in examples, taken from the subject when it gives some. With arguments, it runs yours. Bad input prints a named error and a usage line, and exits with status 1. Quote formulas with single quotes, because the shell interprets `&`, `|`, `!` and `>`.

Three points to state at the start, since they apply everywhere:

- *Signatures.* The subject gives Rust prototypes and allows any language. In Zig a function that allocates takes an allocator, and one that can fail says so in its return type. The remaining parameters are those of the subject, except that `printTruthTable` also takes the writer it prints to.
- *No mathematical library.* `std.math` appears only in tests. `@popCount`, `@clz` and `@round` are compiler builtins, not library calls, and ex00 and ex01 use none of them.
- *One core.* Exercises 03 to 07 and 09 share `Parser.parse`, and all of them except 05 and 06 share `AstNode.evaluate`. Be ready to explain those two first (see ex03).

= ex00: Adder

#label-line("Asked", [Add two `u32` with only `& | ^ << >> =` and comparisons, in $O(log n)$ time and space.])
#terminal(```
$ ./ex00 42 1337
42 + 1337 = 1379
$ ./ex00 4294967295 1
4294967295 + 1 = 0
```)
#source("ex00/Adder.zig", "pub fn adder")
#label-line("Say", [XOR adds each column without carrying. AND finds the columns where both bits are 1, and the shift moves those carries one column left. I add the carries the same way until there are none.])
#question([Why does it stop?], [Each round shifts the carry left, so one more low bit of it is zero every time. After 32 rounds nothing can be left.])
#question([Why is that $O(log n)$?], [The number of rounds is at most one more than the number of bits of the larger input, which is about $log_2 n$. Space is three variables, which is better than the limit.])

= ex01: Multiplier

#label-line("Asked", [Multiply two `u32` with the same operators, in $O(1)$ time and space.])
#terminal(```
$ ./ex01 1337 42
1337 * 42 = 56154
$ ./ex01 65536 65536
65536 * 65536 = 0
```)
#source("ex01/Multiplier.zig", "pub fn multiplier")
#label-line("Say", [This is school multiplication in base 2. For each bit of `b` equal to 1, I add `a` shifted by the position of that bit, using my own adder.])
#question([Why is it $O(1)$ when the adder is $O(log n)$?], [The loop always runs 32 times, and each addition takes at most 32 rounds. The bound comes from the fixed width of the type and does not depend on the values.])
#question([Why does 65536 × 65536 give 0?], [The result is $2^32$, which needs 33 bits. The prototype returns a `u32`, so the result is taken modulo $2^32$.])

= ex02: Gray code

#label-line("Asked", [Return the Gray code of `n`.])
#terminal(```
$ ./ex02 5
7
$ ./ex02 8
12
```)
#source("ex02/GrayCode.zig", "pub fn grayCode")
#label-line("Say", [Each output bit tells whether a bit differs from its left neighbour. When `n` increases by 1, a block of low bits flips together, so only the difference at the edge of that block changes.])
#question([What is it for?], [Position encoders and Karnaugh maps. With one bit changing at a time, a reading taken in the middle of a change is wrong by at most one step. ])

= ex03: Boolean evaluation

#label-line("Asked", [Evaluate a formula in reverse Polish notation made of `0`, `1` and operators, in $O(n)$.])
#terminal(```
$ ./ex03 '1011||='
true
$ ./ex03 '1&'
error: MissingOperand
usage: ./ex03 FORMULA
```)
#source("common/Parser.zig", "for (formula, nodes)")
#source("common/AstNode.zig", "pub fn evaluate")
#label-line("Say", [Operands are pushed on a stack. An operator pops its operands and pushes the node that joins them. At the end one node must remain, the root. Evaluation then visits each node once. Both passes are linear.])
#question([Why build a tree when a stack of booleans is enough?], [For this exercise alone it would be. The subject recommends the tree, and exercises 04 to 07 and 09 all reuse it.])
#question([Why pop `rhs` before `lhs`?], [The right operand was pushed last. It only matters for `>`: `10>` is false and `01>` is true.])
#question([What is `max_depth` for?], [Later passes are recursive. A million `!` would overflow the call stack, so the parser refuses a tree deeper than 2,000 levels with a clean error. The margin matters: in ex05, each `=` becomes two levels.])

= ex04: Truth table

#label-line("Asked", [Print the truth table of a formula with up to 26 variables, in $O(2^n)$.])
#terminal(```
$ ./ex04 'AB>' | cat -e
| A | B | = |$
|---|---|---|$
| 0 | 0 | 1 |$
| 0 | 1 | 1 |$
| 1 | 0 | 0 |$
| 1 | 1 | 1 |$
```)
#source("ex04/TruthTable.zig", "while (true)")
#source("common/AstNode.zig", "pub fn nextAssignment")
#label-line("Say", [One integer holds the value of every variable, with `A` as the most significant bit. Counting upwards gives the rows in the expected order. If some letters are not used, I fill their bits with ones before adding 1 so that the carry crosses them, then I clear them.])
#question([What is $n$ in $O(2^n)$?], [The number of distinct variables. Each of the $2^n$ rows also costs one pass over the formula. Rows are printed as they are computed, so memory does not grow.])
#question([Try `AC&`. Does it print a column for `B`?], [No. Only the letters present in the formula have a column, and there are four rows.])

= ex05: Negation normal form

#label-line("Asked", [Rewrite a formula with only `!`, `&` and `|`, where every `!` directly follows a variable.])
#terminal(```
$ ./ex05 'AB|C&!'
A!B!&C!|
$ ./ex05 'AB='
AB&A!B!&|
```)
#source("ex05/NegationNormalForm.zig", "pub fn normalize")
#source("ex05/NegationNormalForm.zig", "fn conjoin")
#label-line("Say", [For each node I build two results, its normal form and that of its negation. A negation just swaps them. `conjoin` is De Morgan's law: the negation of an AND is the OR of the negations. The other operators are obtained from `conjoin` and `equate` by swapping an operand or the result.])
#question([Show me why `>` is right.], [`A > B` is `!A | B`, which is the negation of `A & !B`. So I conjoin `A` with swapped `B`, then swap the result.])
#question([Why refuse `0` and `1`?], [The input format is that of ex04, which has no constants, and the output may only contain variables and three operators.])

= ex06: Conjunctive normal form

#label-line("Asked", [Rewrite a formula as an AND of ORs, with every `&` at the end. Simplifying is optional and is done here.])
#terminal(```
$ ./ex06 'AB&CD&|'
AC|AD|BC|BD|&&&
$ ./ex06 'AB|AB!|&'
A
$ ./ex06 'AA!&'
AA!&
```)
A clause is two integers: the variables that appear as they are, and the negated ones. Distribution works on the normal form from ex05:
#source("ex06/ConjunctiveNormalForm.zig", "switch (binary.operator)")
Simplification repeats one rule until nothing new appears:
#source("ex06/Clause.zig", "pub fn resolve")
#label-line("Say", [For `&` I concatenate the two lists of clauses. For `|` I combine each clause on the left with each on the right, which is distributivity. Every insertion drops tautologies and clauses implied by another. Then I simplify: `(X | v)` and `(Y | !v)` together imply `(X | Y)`. Repeating this finds every clause that cannot be shortened, and I drop those the others already imply.])
#question([How does this relate to a Karnaugh map?], [A clause is a rectangle of zeros on the map. `A|B` and `A|!B` are two neighbouring rectangles, and resolving them gives `A`, the larger rectangle that covers both. It works for any number of variables.])
#question([Is the result the shortest possible?], [Not always. No clause can be shortened and none is redundant, but another choice of clauses could sometimes be smaller. The number of intermediate clauses can explode, so I stop at 64: beyond that the result is correct but not fully simplified.])
#question([What does the output size look like in the worst case?], [Exponential. The XOR of 14 variables needs $2^13$ clauses. The subject allows it. The alternative (Tseitin) adds new variables, so its result is not equivalent to the input, only satisfiable in the same cases.])

= ex07: SAT

#label-line("Asked", [Say whether some choice of values makes the formula true, in $O(2^n)$.])
#terminal(```
$ ./ex07 'AB&'
true
$ ./ex07 'AB&A!&'
false
```)
#source("ex07/Satisfiability.zig", "var assignment")
#label-line("Say", [I go through the rows of the truth table and stop at the first true one. If the assignment comes back to zero, every row was false.])
#question([Could you use the CNF instead?], [Yes: here a contradiction simplifies to `AA!&`, but only below the 64-clause limit, and building a CNF can itself be exponential. Brute force always works and meets the stated limit.])
#question([How slow is the worst case?], [An unsatisfiable formula with 20 variables takes about 0.09 s, and with 26 about 8 s, in a `safe` build. A debug build is roughly four times slower.])

= ex08: Powerset

#label-line("Asked", [Return all the subsets of a set of integers, in $O(2^n)$ space.])
#terminal(```
$ ./ex08 5 9
P({ 5, 9 })
  {  }
  { 5 }
  { 9 }
  { 5, 9 }
```)
#source("ex08/Powerset.zig", "for (subsets, 0..)")
#label-line("Say", [Each number from 0 to $2^n - 1$ is one subset: bit $i$ says whether element $i$ is taken. `@popCount` gives the size of the subset, so I allocate exactly what is needed.])
#question([Is the space really $O(2^n)$?], [There are $2^n$ subsets. Together they hold $n 2^(n-1)$ elements, which any function returning all of them must store.])
#question([And the powerset of the empty set?], [It holds one set, the empty one. Run `./ex08` without arguments: it is the first example.])

= ex09: Set evaluation

#label-line("Asked", [Evaluate a formula whose variables are sets. `A` is the first set, `B` the second. The universe is the union of all of them.])
#terminal(```
$ ./ex09 'AB&' 0,1,2 0,3,4
{ 0 }
$ ./ex09 'A!B&' 0,1,2 0,3,4
{ 3, 4 }
$ ./ex09 'A!' 0,1,2
{  }
$ ./ex09 'AB&' 1,2
error: SetCountMismatch
usage: ./ex09 FORMULA [SET]... (for example 'AB&' 0,1,2 0,3,4)
```)
#source("ex09/SetEvaluation.zig", "for (sets, 'A'..)")
#source("ex09/SetEvaluation.zig", "for (memberships.keys()")
#label-line("Say", [For each element I record which sets contain it. That is a choice of true variables, so I evaluate the boolean formula of ex03 on it. The element is kept if the result is true.])
#question([Where is the complement computed?], [Nowhere in particular. I only ever test elements that appear in some set, which is the universe of the subject. `A!` keeps those that are not in `A`.])
#question([Why is `B` with one set an error?], [`B` means the second set, and only one was given. The letters used must be exactly the first ones, one per set.])

= ex10: Curve

#label-line("Asked", [Give each pair of `u16` its own value in $[0; 1]$. Optional in the subject.])
#terminal(```
$ ./ex10 1337 42
0.00026022107346454195
$ ./ex10 65535 65535
1
```)
#source("ex10/Curve.zig", "pub fn map")
#source("ex10/Curve.zig", "fn interleave")
#label-line("Say", [This is the Z-order curve shown in the subject. I interleave the bits of `x` and `y` into one 32-bit position, then divide by the last position so that the result covers $[0; 1]$, both ends included.])
#question([Why is it bijective?], [Each input bit has its own place in the position, so different points give different positions. An `f64` has 53 significant bits, enough to keep all $2^32$ quotients distinct.])
#question([Why Z-order rather than Hilbert?], [Both are valid here. Z-order needs no rotation, so the inverse is just as short. Hilbert has the advantage that consecutive positions are always neighbours.])

= ex11: Inverse function

#label-line("Asked", [Recover the pair from the value, so that each function undoes the other. Optional in the subject.])
#terminal(```
$ ./ex11 0.00026022107346454195
(1337, 42)
$ ./ex11 0.5
error: NotOnCurve
usage: ./ex11 N
```)
#source("ex11/InverseCurve.zig", "pub fn reverseMap")
#label-line("Say", [I multiply back, round to the nearest position, and take the even bits for `x` and the odd bits for `y`. Then I map the point forward again and compare with the input.])
#question([Is comparing floats with `!=` safe?], [Here, yes. `map` always performs the same division on the same integers, so a genuine value comes back bit for bit. All $2^32$ points were checked.])
#question([Why is 0.5 refused?], [$0.5 times (2^32 - 1)$ is not an integer, so no point has that value. The set $A$ of the subject has exactly $2^32$ elements, and 0.5 is not one of them.])
#question([Is `@round` a mathematical function?], [In Zig 0.17 it is the conversion from a float to an integer. The older `@intFromFloat` is deprecated in favour of this family. I need a conversion, and rounding is the one that tolerates a tiny error in either direction.])
#question([Why write `!(n >= 0 and n <= 1)`?], [Every comparison with NaN is false. Written this way, NaN is refused as well.])

= Extras and live changes

The prompt draws the tree suggested in ex03 and summarises a formula:
#terminal(```
$ ./ready-set-boole
>>> AB&C|
|
├── &
│   ├── A
│   └── B
└── C
satisfiable: true
NNF: AB&C|
CNF: AC|BC|&
```)

An evaluator may ask for a small change. Adding a NAND operator written `%` touches four functions, and the compiler finds all but the parser, because every `switch` over the operators must list them all:

+ `BinaryOperator` in `AstNode.zig`: add `nand = '%'`, and `.nand => !(lhs and rhs)` in `apply`.
+ `Parser.zig`: add `'%'` to the line that lists the binary operators.
+ `NegationNormalForm.zig`: add `.nand => swap(try conjoin(arena, lhs, rhs))`.
+ `ConjunctiveNormalForm.zig`: add `.nand` to the operators that cannot appear after ex05. Do the same in `isNegationNormal`, in the property test.
