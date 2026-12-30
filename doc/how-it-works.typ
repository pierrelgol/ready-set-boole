#import "style.typ": *
#show: document-style.with(
  title: "Ready, Set, Boole! How it works",
  subtitle: "From two logic gates to a space-filling curve, in Zig 0.17.1",
  text-size: 11.2pt,
)

The project has twelve exercises, and most of them turn out to be the same exercise. Once a formula is a tree, and once a choice of true variables is a single integer, evaluating, printing a truth table, deciding satisfiability and computing with sets are each a loop of a few lines. This document explains those two representations first, then follows each exercise from the idea to the code.

= The shape of the program

#figure(
  kind: image,
  {
    let stage(body, note) = box(width: 88pt, stack(spacing: 5pt,
      rect(width: 100%, height: 30pt, stroke: 1pt + accent, fill: white, align(center + horizon, text(font: sans, size: 8.5pt, weight: "bold", body))),
      align(center, text(size: 7.8pt, fill: muted, note))))
    let arrow = box(height: 30pt, align(horizon, text(fill: highlight, size: 13pt, sym.arrow.r)))
    grid(columns: 7, column-gutter: 7pt, align: top,
      stage([formula], [`AB&C|`]), arrow,
      stage([Parser], [checks and builds]), arrow,
      stage([AstNode tree], [one node per symbol]), arrow,
      stage([exercise], [03 04 05 06 07 09]))
  },
  caption: [Six of the twelve exercises start with the same two steps. Only the last box differs.],
)

The code is split so that each exercise can be read alone:

#table(columns: (auto, 1fr),
  [Path], [Role],
  [`src/common/AstNode.zig`], [The tree, its evaluation and its printing. Also the bit representation of variables.],
  [`src/common/Parser.zig`], [Turns a reverse Polish string into a tree, or returns a named error.],
  [`src/common/Cli.zig`], [Shared by the twelve programs: use the arguments, or built-in examples if there are none.],
  [`src/exNN/Name.zig`], [The function the exercise asks for, followed by its tests.],
  [`src/exNN/main.zig`], [The program the exercise asks for. It becomes `zig-out/bin/exNN`.],
  [`src/main.zig`], [An interactive prompt that draws the tree and prints every normal form.],
)

Functions that need memory take an allocator, as is usual in Zig. Except for `powerset`, whose result lives in an arena supplied by the caller, each one opens an _arena_, puts the tree and all temporary data in it, and frees everything at once when it returns. Only the result, if there is one, belongs to the caller.

Compared with the original version of the project, the core is smaller. The hand-written stack, queue and linked list are gone because the standard `ArrayList` does the job, and the terminal library `linenoize` is gone because its latest version targets Zig 0.15.2 and cannot be built with 0.17.1.

= A formula is a tree

In reverse Polish notation an operator comes after its operands, so parentheses are never needed. Reading it takes one stack. A letter or a digit is pushed. An operator pops its operands and pushes the node that joins them. When the string ends, the stack must hold exactly one node, the root.

#grid(columns: (1.25fr, 1fr), column-gutter: 16pt, align: horizon,
  table(columns: (auto, auto, 1fr),
    [Read], [Action], [Stack afterwards],
    [`1`], [push], [`1`],
    [`0`], [push], [`1` #h(6pt) `0`],
    [`|`], [pop two, push one], [`(1|0)`],
    [`1`], [push], [`(1|0)` #h(6pt) `1`],
    [`&`], [pop two, push one], [`((1|0)&1)`],
  ),
  figure(tree(130pt, 92pt, ((72, 12, "&"), (40, 45, "|"), (104, 45, "1"), (16, 78, "1"), (64, 78, "0")), ((0, 1), (0, 2), (1, 3), (1, 4))),
    caption: [The tree for `10|1&`.]),
)

A node is a tagged union, so a value has no children, a negation has exactly one and a binary operator exactly two. A malformed node cannot be written down, and no later pass has to check for a missing child.

#source("common/AstNode.zig", "pub const Binary = struct")

The parser makes every syntax check, so later passes can trust the tree. Rules specific to one exercise, such as refusing variables in ex03, are checked by that exercise. An operator with too few operands gives `MissingOperand`. Operands left over at the end give `MissingOperator`. The second operand is popped first, which matters for `>`, the only operator that is not symmetric.

There is one more check. Every later pass over the tree is recursive, and a string of a million `!` would build a tree a million levels deep and overflow the call stack. The parser records the depth of each subtree and refuses anything deeper than 2,000 levels with `FormulaTooDeep`. Length alone is not limited: a balanced formula of 524,287 symbols evaluates in 0.035 s, even in a debug build.

= A choice of variables is an integer <assignments>

To evaluate a formula with variables we must know which ones are true. There are at most 26, so a 26-bit integer holds the whole answer, one bit per letter. `A` gets the most significant bit and `Z` the least significant one.

#source("common/AstNode.zig", "pub fn evaluate")

Evaluation visits each node once, so it is linear in the length of the formula. A variable is a mask with a single bit, and "is it true?" becomes one `&`.

Truth tables and satisfiability must go through every combination. If the formula uses all the letters from `A` on, that is simple counting. If it uses only `A` and `C`, we want to count while skipping the bit of `B`. The trick is to fill the unused bits with ones before adding 1, so that the carry passes straight through them, and to clear them afterwards.

#source("common/AstNode.zig", "pub fn nextAssignment")

#figure(
  table(columns: 5, align: center + horizon,
    [Current `ABC`], [Unused bit filled], [Plus one], [Unused bit cleared], [Meaning],
    [`000`], [`010`], [`011`], [`001`], [`C` is true],
    [`001`], [`011`], [`100`], [`100`], [`A` is true],
    [`100`], [`110`], [`111`], [`101`], [both are true],
    [`101`], [`111`], [`000`], [`000`], [back to the start],
  ),
  caption: [Counting over `A` and `C` only. The return to zero ends the loop, so no counter is needed.],
)

Because `A` is the most significant bit, this order is exactly the order of the rows in the table the subject prints.

= Arithmetic with gates (ex00, ex01, ex02)

== Adder

Adding two bits gives a sum bit, which is their XOR, and a carry, which is their AND and belongs one column to the left. The same is true of 32 columns at once. XOR adds every column while forgetting the carries, and AND followed by a shift finds the forgotten carries. The carries must then be added too, so the step repeats until none remain.

#grid(columns: (1.7fr, 1fr), column-gutter: 16pt, align: horizon,
  source("ex00/Adder.zig", "pub fn adder"),
  figure(table(columns: 3, align: center + horizon,
    [Round], [`sum`], [`carry`],
    [start], [`0011`], [`0101`],
    [1], [`0110`], [`0010`],
    [2], [`0100`], [`0100`],
    [3], [`0000`], [`1000`],
    [4], [`1000`], [`0000`],
  ), caption: [3 + 5 = 8.]),
)

Two facts prove it correct. First, `sum + carry`, taken modulo $2^32$, never changes from one round to the next, so when the carry is zero the sum is the answer. Second, each round shifts the carry left, so after round $k$ its lowest $k$ bits are zero, and 32 rounds always suffice. The number of rounds is at most one more than the number of bits of the larger input, so it grows like $log_2 n$. A result above $2^32 - 1$ wraps around, as it does for any 32-bit unsigned integer.

== Multiplier

This is the long multiplication taught in school, in base 2. Each bit of `b` that is 1 contributes a copy of `a` shifted by the position of that bit. The additions go through `adder`, because `+` is not allowed.

#source("ex01/Multiplier.zig", "pub fn multiplier")

For $6 times 5$, `b` is `101`. Bit 0 adds 6, bit 1 adds nothing, bit 2 adds 24, and the result is 30. The loop always runs 32 times whatever the numbers are, which is why the time is constant.

== Gray code

In a Gray code, two consecutive numbers differ by a single bit. Ordinary binary does not have this property: going from 3 (`011`) to 4 (`100`) changes three bits. The conversion keeps a 1 only where a bit differs from its left neighbour, and that is one XOR.

#source("ex02/GrayCode.zig", "pub fn grayCode")

It works because adding 1 to a number flips a block of bits at its right end, turning `0111` into `1000`. Inside that block the neighbours all flip together, so their differences stay the same. Only the difference at the left edge of the block changes.

= Truth table and satisfiability (ex03, ex04, ex07)

`evalFormula` parses, refuses variables, and evaluates with no variable set to true. The other two exercises add the counting loop from @assignments.

The truth table prints one row per assignment and writes it immediately. Nothing is stored, so the memory used does not depend on the number of rows. Satisfiability is the same loop, stopped at the first row that is true:

#source("ex07/Satisfiability.zig", "pub fn sat")

With $n$ variables there are $2^n$ rows, and each costs one pass over the formula. An unsatisfiable formula is the worst case because every row must be tried. In a `safe` build, 20 variables take 0.09 s and all 26 take about 8 s.

A formula without variables has one row. The loop handles it without a special case, because stepping through the subsets of an empty set returns to zero immediately.

= Negation normal form (ex05)

In negation normal form, `!` appears only directly after a variable, and the only other operators are `&` and `|`. De Morgan's laws push a negation one level down, and two negations cancel.

The usual method walks down the tree carrying a "negated" flag. That is wasteful for `=` and `^`, whose expansions need both `A` and `!A` on each side, so every level visits its children several times. This implementation goes upwards instead. For every node it builds two results at once: the normal form of the node, and the normal form of its negation.

#figure(
  table(columns: (auto, 1fr, 1fr),
    [Node], [Affirmed form], [Negated form],
    [variable `A`], [`A`], [`A!`],
    [`!X`], [negated form of `X`], [affirmed form of `X`],
    [`X & Y`], [`X & Y`], [`!X | !Y`],
    [`X | Y`], [`X | Y`], [`!X & !Y`],
    [`X > Y`], [`!X | Y`], [`X & !Y`],
    [`X = Y`], [`(X & Y) | (!X & !Y)`], [`(X & !Y) | (!X & Y)`],
    [`X ^ Y`], [`(X & !Y) | (!X & Y)`], [`(X & Y) | (!X & !Y)`],
  ),
  caption: [Both columns only use forms already computed for `X` and `Y`. Here `!X` stands for the negated form of `X`.],
)

Negating is now a swap of the two results. The table is also shorter than it looks: every row except the variable can be obtained from `&` and `=` by swapping something, and that is how the code is written.

#source("ex05/NegationNormalForm.zig", "return switch (binary.operator)")

Take `AB|C&!`. The pair for `AB|` is `AB|` and `A!B!&`. The pair for `AB|C&` is `AB|C&` and `A!B!&C!|`. The final `!` swaps them, and the answer is `A!B!&C!|`, as in the subject.

Each symbol creates a fixed number of nodes, so building the result is linear in time and memory, and equal parts are shared rather than copied. Writing it out as text cannot share anything, so a long chain of `=` still prints a formula that doubles at each step.

= Conjunctive normal form (ex06)

A formula is in conjunctive normal form when it is an AND of _clauses_, and a clause is an OR of variables, each possibly negated. The subject also wants every `&` at the end of the string.

== Clauses as two integers

The order of the variables in a clause does not matter and repeating one is pointless, so a clause is a set. Two 26-bit masks describe it: the variables that appear as they are, and those that appear negated.

#table(columns: (1fr, 1.3fr),
  [Question about clauses], [Answer with masks],
  [Is `X` always true?], [Some variable is in both masks of `X`.],
  [What is `X | Y`?], [OR of the masks.],
  [Does `X` imply `Y`?], [Every variable of `X` is in `Y`, with the same sign.],
)

If `X` implies `Y`, then `X & Y` is just `X`. So whenever a clause is inserted, clauses it implies are removed, and it is not inserted if it is implied itself. This is _absorption_, and it keeps the lists short from the start.

== Distribution

The starting point is the normal form of ex05. A variable gives one clause. For `&`, the two lists of clauses are concatenated. For `|`, distributivity says to combine every clause on the left with every clause on the right:

$ (A and B) or (C and D) quad = quad (A or C) and (A or D) and (B or C) and (B or D) $

The normal form shares subtrees, so the result for each node is remembered. Without that, `A^A^A^...` with 24 terms took 6.5 s and 5.4 GB to print the four characters `AA!&`. With it, 2,000 terms take about 0.01 s.

== Simplification

The subject suggests a Karnaugh map as an optional improvement. A map is a drawing for people and stops being practical beyond about five variables. The program reaches the same goal with one rule on clauses, called _resolution_: if one clause contains $v$ and another contains $not v$, then together they imply the rest of both.

$ (X or v) and (Y or not v) quad ==> quad (X or Y) $

#figure(
  table(columns: (auto, 1fr, 1fr),
    [Step], [`(A|B) & (A|!B)`], [`(A|B) & (!A|C) & (B|C)`],
    [1. Resolve until nothing is new], [On `B`: gives `A`, which absorbs both clauses.], [On `A`: gives `B|C`, already present.],
    [2. Drop what the others imply], [Nothing to drop.], [`B|C` comes back from the first two, so it goes.],
    [Result], [`A`], [`AB|A!C|&`],
  ),
  caption: [Step 1 finds the largest groups of a Karnaugh map, step 2 removes groups already covered by others.],
)

After step 1 the list holds every _prime_ clause, meaning every implied clause that cannot lose a variable. Step 2 removes each clause in turn, resolves the others again, and checks whether the removed one is implied by the result.

#source("ex06/ConjunctiveNormalForm.zig", "fn simplify")

The number of prime clauses can explode, so the program stops at 64: beyond that the result is correct but not fully simplified. If the limit is never reached, no clause of the result is redundant, but it is not guaranteed to be the smallest one possible: which clauses remain can depend on the order in which they are tried.

If every clause disappears, the formula is always true. If the empty clause appears, it is always false. Neither can be written with variables alone in a shorter way, so the program prints `AA!|` or `AA!&`, with the first variable of the formula.

= Sets (ex08, ex09)

== Powerset

A subset is one yes-or-no choice per element, so the subsets of a set of $n$ elements are the integers from 0 to $2^n - 1$ read in binary. For `{1, 2, 3}`, the number 5 is `101` and selects the first and the third element, `{1, 3}`. The outer loop counts, and the inner loop copies the selected elements. There are $2^n$ subsets, holding $n 2^(n-1)$ elements in total. The function refuses more than 31 elements, since the list of $2^32$ slices alone would need 64 GiB.

== Evaluating a formula on sets

The subject points out that union, intersection and complement mirror OR, AND and NOT. The program uses this literally. An element belongs to $A inter B$ when "it is in $A$" and "it is in $B$" are both true. So for each element, record which sets contain it, read that as an assignment of the variables, and evaluate the ordinary boolean formula.

#figure(
  table(columns: 5, align: center + horizon,
    [Element], [In `A`], [In `B`], [`AB&`], [`AB^`],
    [0], [1], [1], [*1*], [0],
    [1], [1], [0], [0], [*1*],
    [2], [1], [0], [0], [*1*],
    [3], [0], [1], [0], [*1*],
    [4], [0], [1], [0], [*1*],
  ),
  caption: [With `A = {0,1,2}` and `B = {0,3,4}`, each element is one row of the truth table. `AB&` keeps `{0}` and `AB^` keeps `{1,2,3,4}`.],
)

#source("ex09/SetEvaluation.zig", "for (memberships.keys()")

A hash map collects the memberships in one pass over the sets. Its keys are the union of all the sets, which is precisely the universe the subject defines for the complement. `A!` with a single set therefore gives the empty set, with no special case.

= A plane inside a line (ex10, ex11)

The exercise asks for a function that gives each point of a $65536 times 65536$ grid its own number between 0 and 1, and for the inverse function. The program follows the Z-order curve: it interleaves the bits of the two coordinates, `x` on the even positions and `y` on the odd ones.

#grid(columns: (1fr, 1.35fr), column-gutter: 18pt, align: horizon,
  figure(
    {
      let points = range(64).map(position => {
        let x = 0
        let y = 0
        for bit in range(3) {
          x += calc.rem(calc.quo(position, calc.pow(4, bit)), 2) * calc.pow(2, bit)
          y += calc.rem(calc.quo(position, 2 * calc.pow(4, bit)), 2) * calc.pow(2, bit)
        }
        (x * 17pt + 6pt, y * 17pt + 6pt)
      })
      box(width: 131pt, height: 131pt, {
        for index in range(63) {
          place(line(start: points.at(index), end: points.at(index + 1), stroke: 0.9pt + accent))
        }
        for (x, y) in points { place(dx: x - 1.8pt, dy: y - 1.8pt, circle(radius: 1.8pt, fill: highlight)) }
      })
    },
    caption: [The curve on an 8 × 8 grid, from the top left corner. The same Z repeats at every scale.],
  ),
  [
    For `x = 2` (`10`) and `y = 3` (`11`), interleaving gives `1110`, so the point is number 14 on the curve.


    No bit is lost or mixed, so two different points always get different positions. The position is a 32-bit integer from 0 to $2^32 - 1$, and dividing by $2^32 - 1$ brings it into $[0; 1]$ with both ends reached.
  ],
)

#source("ex10/Curve.zig", "fn interleave")

The inverse multiplies, rounds to the nearest integer, and separates the bits again. Rounding is safe because an `f64` has 53 significant bits: the relative error of the division is at most $2^(-53)$, so after multiplying by about $2^32$ the error stays near $2^(-20)$, far below the one half that would change the rounded value. Most numbers in $[0; 1]$ are not the image of any point. The function maps its answer forward again and returns `NotOnCurve` if it does not land exactly on the input.

= One formula through every exercise

Take $(A => B) and C$, written `AB>C&`. The same tree goes into each program:

#grid(columns: (1fr, 1.5fr), column-gutter: 16pt, align: horizon,
  figure(tree(130pt, 92pt, ((72, 12, "&"), (40, 45, ">"), (104, 45, "C"), (16, 78, "A"), (64, 78, "B")), ((0, 1), (0, 2), (1, 3), (1, 4))),
    caption: [The tree for `AB>C&`.]),
  terminal(```
$ ./ex04 'AB>C&'
| A | B | C | = |
|---|---|---|---|
| 0 | 0 | 0 | 0 |
| 0 | 0 | 1 | 1 |
| 0 | 1 | 0 | 0 |
| 0 | 1 | 1 | 1 |
| 1 | 0 | 0 | 0 |
| 1 | 0 | 1 | 0 |
| 1 | 1 | 0 | 0 |
| 1 | 1 | 1 | 1 |
$ ./ex05 'AB>C&'
A!B|C&
$ ./ex06 'AB>C&'
A!B|C&
$ ./ex07 'AB>C&'
true
$ ./ex09 'AB>C&' 1,2,3 2,3,4 3,4,5
{ 3, 4, 5 }
```),
)

The normal forms follow from the ex05 rule for `>`: `AB>` becomes `A!B|`, and the result is already an AND of two clauses, so ex05 and ex06 agree. The table has three true rows, so the formula is satisfiable. The sets give the same answer element by element: 3 is in all three sets, which is the row `1 1 1`. The element 4 is in `B` and `C` only, row `0 1 1`, and 5 is in `C` only, row `0 0 1`. These are exactly the three true rows.

= Costs and checks

#table(columns: (auto, auto, 1fr),
  [Exercise], [Limit of the subject], [This implementation],
  [00 Adder], [time and space $O(log n)$], [At most 32 rounds, three variables.],
  [01 Multiplier], [time and space $O(1)$], [Always 32 rounds, each with one bounded addition.],
  [03 Evaluation], [time $O(n)$], [One pass to parse, one to evaluate.],
  [04 Table, 07 SAT], [time $O(2^n)$], [$2^n$ rows for $n$ variables, each a pass over the formula. No row is stored.],
  [05 NNF, 06 CNF], [none], [NNF is built in linear time. The printed text, and the number of clauses, can grow exponentially.],
  [08 Powerset], [space $O(2^n)$], [$2^n$ subsets, plus the elements they contain.],
  [09 Sets], [none], [One pass over the sets, then one evaluation per distinct element.],
  [02, 10, 11], [none], [Constant time and no allocation.],
)

Malformed input is refused: the program prints the name of the error and exits with status 1. The constants `0` and `1` are not in the tables of ex04, ex07 and ex09, but they have an obvious meaning there, so those three accept them.

#table(columns: (auto, auto, 1fr),
  [Error], [Example], [Meaning],
  [`EmptyFormula`], [`ex03 ''`], [There is nothing to evaluate.],
  [`InvalidCharacter`], [`ex03 '1a&'`], [A symbol outside the two tables of the subject. Spaces count.],
  [`MissingOperand`], [`ex03 '1&'`], [An operator came before enough operands.],
  [`MissingOperator`], [`ex03 '11'`], [Several operands remain and nothing joins them.],
  [`FormulaTooDeep`], [2,000 `!` after a digit], [The tree would be too deep for the recursive passes.],
  [`UnexpectedVariable`], [`ex03 'A'`], [Evaluation needs constants only.],
  [`UnexpectedConstant`], [`ex05 'A1&'`], [The normal forms may only contain variables.],
  [`SetCountMismatch`], [`ex09 'AB&' 1,2`], [The letters do not match the sets, one for one.],
  [`SetTooLarge`], [32 elements for ex08], [The result could not fit in memory.],
  [`OutOfRange`], [`ex11 2`], [The number is outside $[0; 1]$, or is NaN.],
  [`NotOnCurve`], [`ex11 0.5`], [No point of the grid has this value.],
  [`Overflow`], [`ex10 65536 0`], [The number does not fit the type in the prototype.],
)

`zig build test` runs the examples of the subject, edge cases, and random tests that compare the adder and multiplier with the machine's own operators. A property test then generates 3,000 random formulas over five variables. For each one it checks that the parser and the printer are inverses, that both normal forms have the required shape and agree with the original on every row of the truth table, and that `sat` gives the same answer as the table. During review, the programs were also compared with separate Python versions on almost a million cases, and `reverseMap` was checked on all $2^32$ points.
