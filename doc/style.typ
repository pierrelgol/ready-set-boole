#let accent = rgb("#1F3A5F")
#let highlight = rgb("#B4531A")
#let muted = rgb("#5F6B73")
#let panel = rgb("#F4F2EC")
#let hairline = rgb("#D5D0C4")
#let sans = ("Avenir Next", "Helvetica Neue")
#let mono = ("Menlo",)

#let document-style(title: "", subtitle: "", text-size: 10.8pt, heading-numbering: "1.", body) = {
  set document(title: title)
  set page(
    paper: "a4",
    margin: (x: 1.9cm, top: 1.8cm, bottom: 1.7cm),
    footer: context text(font: sans, size: 7.5pt, fill: muted)[#title #h(1fr) #counter(page).display() / #counter(page).final().first()],
  )
  set text(font: ("Charter", "Libertinus Serif"), size: text-size, lang: "en")
  set par(justify: true, leading: 0.68em, spacing: 1.05em)
  set list(indent: 4pt, spacing: 0.65em)
  set heading(numbering: heading-numbering)
  show heading.where(level: 1): it => block(above: 1.5em, below: 0.8em, sticky: true, text(font: sans, size: 14pt, weight: "bold", fill: accent, it))
  show heading.where(level: 2): it => block(above: 1.1em, below: 0.6em, sticky: true, text(font: sans, size: 10.5pt, weight: "bold", fill: accent, it.body))
  show raw: set text(font: mono)
  show raw.where(block: false): set text(size: 1.08em)
  show raw.where(block: true): it => block(width: 100%, fill: panel, stroke: (left: 2pt + accent), inset: (x: 9pt, y: 7pt), breakable: false, {
    set par(justify: false, leading: 0.5em)
    text(size: 7.7pt, it)
  })
  show figure.caption: set text(size: 8.6pt, fill: muted)
  show figure: set block(above: 1.1em, below: 1.1em)
  set table(stroke: (x, y) => (bottom: 0.5pt + hairline), align: left + horizon, inset: (x: 6pt, y: 4.2pt), fill: (x, y) => { if y == 0 { panel } })
  show table: set text(size: 9.4pt)
  show table: set par(justify: false)
  show table.cell.where(y: 0): set text(font: sans, weight: "bold", fill: accent)

  text(font: sans, size: 23pt, weight: "bold", fill: accent, title)
  v(-10pt)
  text(size: 11.5pt, style: "italic", fill: muted, subtitle)
  v(2pt)
  line(length: 100%, stroke: 1pt + accent)
  body
}

// Copies a declaration out of the real source, from its first line to its closing brace.
#let source(path, start) = {
  let lines = read("../src/" + path).split("\n")
  let first = lines.position(line => line.trim().starts-with(start))
  assert(first != none, message: start + " is missing from " + path)
  let indentation = lines.at(first).len() - lines.at(first).trim(at: std.start).len()
  let count = lines.slice(first).position(line => line == " " * indentation + "}" or line == " " * indentation + "};")
  let kept = lines.slice(first, first + count + 1).map(line => line.slice(calc.min(indentation, line.len())))
  block(below: 0.4em, sticky: true, text(font: sans, size: 7.8pt, fill: muted, "src/" + path))
  raw(kept.join("\n"), block: true, lang: "zig")
}

#let terminal(content) = block(width: 100%, fill: rgb("#23282E"), inset: (x: 9pt, y: 7pt), radius: 2pt, breakable: false, {
  set par(justify: false, leading: 0.5em)
  text(font: mono, size: 7.6pt, fill: rgb("#E8E6E0"), content.text.split("\n").map(line => {
    if line.starts-with("$ ") { text(fill: rgb("#F2B880"), line) } else { line }
  }).join(linebreak()))
})

#let label-line(name, body) = par[#text(font: sans, size: 8.6pt, weight: "bold", fill: highlight, name) #h(3pt) #body]

#let question(asked, answer) = block(above: 0.75em, below: 0.75em, inset: (left: 9pt), stroke: (left: 1.5pt + highlight))[
  #text(weight: "bold")[#asked] \
  #answer
]

// Nodes are (x, y, label), edges are pairs of node indices; coordinates in points.
#let tree(width, height, nodes, edges) = box(width: width, height: height, {
  for (from, to) in edges {
    let (x1, y1, _) = nodes.at(from)
    let (x2, y2, _) = nodes.at(to)
    place(line(start: (x1 * 1pt, y1 * 1pt), end: (x2 * 1pt, y2 * 1pt), stroke: 0.8pt + muted))
  }
  for (x, y, name) in nodes {
    place(dx: x * 1pt - 10pt, dy: y * 1pt - 10pt, circle(radius: 10pt, fill: white, stroke: 1pt + accent, align(center + horizon, text(font: mono, size: 8.5pt, name))))
  }
})
