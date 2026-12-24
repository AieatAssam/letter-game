import AppKit
// Candidates: BSD /usr/share/dict/web2 (public domain) plus regular inflections; kept only if the macOS en_GB or en_US speller accepts them.
let dir = CommandLine.arguments[1]
func words(_ p: String) -> [String] { (try! String(contentsOfFile: p, encoding: .utf8)).split(whereSeparator: { !$0.isLetter }).map(String.init) }
var cand = Set<String>()
let base = words("/usr/share/dict/web2").filter { $0.count >= 2 && $0.count <= 9 && $0 == $0.lowercased() }
for w in base {
  cand.insert(w)
  let e = w.hasSuffix("e"), y = w.hasSuffix("y")
  let st = String(w.dropLast())
  for s in ["s","es","ed","ing","er","ers","est","ly","y"] { cand.insert(w + s) }
  if e { for s in ["ed","ing","er","ers","est","y"] { cand.insert(st + s) } }
  if y { for s in ["ies","ied","ier","iest","ily"] { cand.insert(st + s) } }
  if let l = w.last { for s in ["ed","ing","er","ers"] { cand.insert(w + String(l) + s) } }
}
let must = Set(words(dir + "/common.txt") + words(dir + "/themes.txt").filter { $0 != "" })
let list = Array(cand.filter { $0.count >= 3 && $0.count <= 9 && $0.allSatisfy { $0.isASCII } })
let part = Int(CommandLine.arguments[2])!, of = Int(CommandLine.arguments[3])!
let sc = NSSpellChecker.shared
var out: [String] = []
for (i, w) in list.sorted().enumerated() where i % of == part {
  autoreleasepool {
    for lang in ["en_GB", "en_US"] {
      let r = sc.checkSpelling(of: w, startingAt: 0, language: lang, wrap: false, inSpellDocumentWithTag: 0, wordCount: nil)
      if r.location == NSNotFound || r.length == 0 { out.append(w); break }
    }
  }
}
if part == 0 { out += must.filter { $0.count >= 3 && $0.count <= 9 } }
print(out.joined(separator: "\n"))
