enum SecretPattern {
  static func ranges(in text: String) -> [Range<String.Index>] {
    var ranges: [Range<String.Index>] = []
    var rest = text[...]
    while let start = rest.firstIndex(where: isNamePart) {
      let name = rest[start...].prefix(while: isNamePart)
      rest = rest[name.endIndex...]
      guard Secrets.isSecret(name: String(name)), !namesAnError(name), let value = value(of: name, in: rest)
      else { continue }
      ranges.append(value.startIndex..<value.endIndex)
      rest = rest[value.endIndex...]
    }
    return ranges
  }

  private static func isNamePart(_ character: Character) -> Bool {
    character.isLetter || character.isNumber || "_.-".contains(character)
  }

  private static func namesAnError(_ name: Substring) -> Bool {
    name.hasSuffix("Error") || name.hasSuffix("Exception")
  }

  private static func value(of name: Substring, in text: Substring) -> Substring? {
    guard let start = valueStart(after: name, in: text) else { return nil }
    let pattern =
      #/
      (?i)
      (?! (?: true | false | null ) \b )
      (?:
        " (?: \\. | [^"\\] )*
        | ' [^']*
        | \\+ ["'] [^"'\\]*
        | (?: (?: bearer | basic ) [\ \t]+ )? (?! [\[{] ) [^\s"'\\&\x1B]+
      )
    /#
    let value = text[start...].prefixMatch(of: pattern)?.output.drop { "\"'\\".contains($0) }
    return value?.isEmpty == true ? nil : value
  }

  private static func valueStart(after name: Substring, in text: Substring) -> String.Index? {
    let separator =
      #/
      (?:
        \\*["'] [\ \t]* (?: => | [:=] )
        | (?: \x1B\[[\d;]*m )* [\ \t]* (?: => | := | = | : (?= [\ \t"'\x1B] ) )
      )
      [\ \t]* (?: \x1B\[[\d;]*m )*
    /#
    if let match = text.prefixMatch(of: separator) { return match.range.upperBound }
    return text.first == ":" && !looksLikeAHost(name) ? text.index(after: text.startIndex) : nil
  }

  private static func looksLikeAHost(_ name: Substring) -> Bool {
    name.firstMatch(of: /(?i)(?:key|token|secret|password)(?![a-z])/) == nil
  }
}
