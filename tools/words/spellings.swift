import AppKit
// Fills in the other spelling of every word (centre and center, honour and honor), kept only if the macOS en_GB or en_US speller accepts it.
// swift tools/words/spellings.swift game/words/words.txt   prints the words that are missing
let have = Set((try! String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8)).split(separator: "\n").map(String.init))
let web = (try! String(contentsOfFile: "/usr/share/dict/web2", encoding: .utf8)).split(separator: "\n").map(String.init).filter { $0.count >= 3 && $0.count <= 9 && $0 == $0.lowercased() }
let pairs = [("our", "or"), ("or", "our"), ("er", "re"), ("ers", "res"), ("iz", "is"), ("yz", "ys"), ("l", "ll"), ("ens", "enc"), ("og", "ogue"), ("ae", "e"), ("oe", "e"), ("ay", "ey"), ("p", "pp"), ("ement", "ment"), ("ment", "ement")]
let extra = "centre centres centred theatre theatres metre metres litre litres fibre fibres favourite favour favours honour honours neighbour rumour harbour armour vapour flavour humour labour parlour saviour programme jewellery kerb kerbs cheque tyre tyres sceptre spectre lustre meagre calibre ochre acre ogre realise realised organise recognise apologise practise practised licence licensed grey greys mum mums mummy tonne tonnes storey storeys yoghurt cosy cosier cosiest doughnut moustache pyjamas aeroplane aluminium sulphur draught draughts woollen marvellous skilful wilful fulfil enrol enrols instal modelled levelled labelled jeweller traveller towelling cancelled signalled counsellor whilst amongst learnt burnt dreamt spelt spilt leapt smelt maths sweets lorry nappy torch plaits plait plaited sizeable ageing judgement likeable acknowledge manoeuvre anaemic paediatric encyclopaedia mediaeval".split(separator: " ").map(String.init)
var cand = Set(extra)
for w in Set(web).union(have) {
  for (x, y) in pairs {
    if x == "er" || x == "ers" || x == "og" { if w.hasSuffix(x) { let v = String(w.dropLast(x.count)) + y; cand.insert(v); if x == "er" { cand.insert(v + "d"); cand.insert(v + "s") } }; continue }
    var from = w.startIndex
    while let r = w.range(of: x, range: from..<w.endIndex) {
      let v = w.replacingCharacters(in: r, with: y); cand.insert(v)
      if x == "or" || x == "iz" || x == "yz" { for s in ["s", "d", "ed", "ful"] { cand.insert(v + s) } }
      from = w.index(after: r.lowerBound)
    }
  }
}
let todo = cand.subtracting(have).filter { $0.count >= 3 && $0.count <= 9 }.sorted()
FileHandle.standardError.write("\(todo.count) to check\n".data(using: .utf8)!)
let sc = NSSpellChecker.shared
for w in todo {
  autoreleasepool {
    for lang in ["en_GB", "en_US"] {
      let r = sc.checkSpelling(of: w, startingAt: 0, language: lang, wrap: false, inSpellDocumentWithTag: 0, wordCount: nil)
      if r.location == NSNotFound || r.length == 0 { print(w); break }
    }
  }
}
