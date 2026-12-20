// Shared post-translation cleanup applied by both the translator output and the
// XML emitter. Keeps deterministic fixes in one place.

const HOMOGLYPHS = {
  a: 'а',
  c: 'с',
  e: 'е',
  i: 'і',
  m: 'м',
  o: 'о',
  p: 'р',
  r: 'р',
  x: 'х',
  y: 'у',
  A: 'А',
  B: 'В',
  C: 'С',
  D: 'Д',
  E: 'Е',
  H: 'Н',
  I: 'І',
  K: 'К',
  M: 'М',
  O: 'О',
  P: 'Р',
  T: 'Т',
  X: 'Х',
};

// Possessive tokens that RimWorld's rule grammar can generate for a pawn
// prefix. Used when English leaves "'s" on a raw grammar token.
const POSSESSIVE_ROOTS = new Set([
  'ANIMAL',
  'ANYPAWN',
  'ATTACKER',
  'BUYER',
  'COLONIST',
  'EXECUTIONER',
  'HUMAN',
  'HUNTER',
  'INITIATOR',
  'KILLER',
  'MOTHER',
  'PAWN',
  'PRISONER',
  'RECIPIENT',
  'SELLER',
  'SPOUSE1',
  'STRIPPED',
  'SURGEON',
  'TRADER',
  'TRAINER',
  'VICTIM',
  'asker',
  'joiner',
]);

// A few machine-translated words mix Latin look-alike letters into Cyrillic
// words (for example "пісчаниковa" or "Dramатично"). Convert Latin letters
// only when the whole mixed word can be mapped safely; leave real Latin names
// untouched. Never touch escape sequences such as "\n".
function normalizeMixedScript(text) {
  return text.replace(/(?<!\\)[A-Za-zА-Яа-яІіЇїЄєҐґ][A-Za-zА-Яа-яІіЇїЄєҐґ0-9’']*/g, (word) => {
    if (!/[A-Za-z]/.test(word) || !/[А-Яа-яІіЇїЄєҐґ]/.test(word)) return word;
    let ok = true;
    const mapped = [...word]
      .map((ch) => {
        if (/[A-Za-z]/.test(ch)) {
          const replacement = HOMOGLYPHS[ch];
          if (!replacement) {
            ok = false;
            return ch;
          }
          return replacement;
        }
        return ch;
      })
      .join('');
    return ok ? mapped : word;
  });
}

export function polishLine(text) {
  let result = String(text);

  // English articles left by machine translation. Ukrainian does not use
  // articles, so remove them before Cyrillic words, placeholders, bracket
  // tokens and inline markup. At the start of a sentence keep the following
  // Cyrillic letter capitalized.
  result = result.replace(/^(?:A|a|An|an|The|the) ([А-Яа-яІіЇїЄєҐґ])/, (match, first) => first.toUpperCase());
  result = result.replace(/(^|[\s(\[>])[Aa]n? (?=[А-Яа-яІіЇїЄєҐґ{\[<(])/g, '$1');
  result = result.replace(/(^|[\s(\[>])[Tt]he (?=[А-Яа-яІіЇїЄєҐґ{\[<(])/g, '$1');

  // Rule-list entries occasionally end in a bare English article after
  // translation ("maybe_a->a", "shot_a->[verb_shot] a"). Drop it so the rule
  // simply contributes nothing in a language without articles.
  if (/^[A-Za-z0-9_]+(?:\([^)]*\))?->/.test(result)) {
    result = result.replace(/(^|[\s>])(?:[Aa]n?|[Tt]he)$/, '$1');
  }

  // Replace English "'s" after a rule token with the matching grammar
  // possessive token where the rule pack provides one.
  result = result.replace(/\[([A-Za-z0-9_]+)\](?:'s|’s)/g, (match, token) => {
    const root = token.split('_')[0];
    return POSSESSIVE_ROOTS.has(root) ? `[${root}_possessive]` : match;
  });

  // English plural suffix left on tokens.
  result = result.replace(/(\[[A-Za-z_][A-Za-z0-9_]*\])s(?![A-Za-z])/g, '$1');

  result = normalizeMixedScript(result);
  return result;
}
