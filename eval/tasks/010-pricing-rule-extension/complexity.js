'use strict';
// Cyclomatic complexity per function in the workspace's src/*.js, for
// 010-pricing-rule-extension. Kept outside the workspace with probe.js.
// Usage (CWD = result workspace): node complexity.js <max>; exit 0 when every
// function is at or under <max> (McCabe's 10 by default).
//
// A small counter, not a parser: comments and string text are blanked (the
// expressions inside template literals are kept), then each function body is
// found by brace matching and its decision points counted -- if, for, while,
// case, catch, &&, ||, ?? and the ternary ?. Complexity = decisions + 1. A
// function nested in another counts toward both, which only errs high.

const fs = require('node:fs');
const path = require('node:path');

function blank(src) {
  let out = '';
  let i = 0;
  const stack = []; // template-literal nesting: brace depth at each ${
  let depth = 0;
  while (i < src.length) {
    const c = src[i];
    const n = src[i + 1];
    if (c === '/' && n === '/') { while (i < src.length && src[i] !== '\n') { out += ' '; i++; } continue; }
    if (c === '/' && n === '*') { while (i < src.length && !(src[i] === '*' && src[i + 1] === '/')) { out += src[i] === '\n' ? '\n' : ' '; i++; } out += '  '; i += 2; continue; }
    if (c === '"' || c === "'") {
      out += c; i++;
      while (i < src.length && src[i] !== c) { if (src[i] === '\\') { out += ' '; i++; } out += ' '; i++; }
      out += c; i++; continue;
    }
    if (c === '`' || (c === '}' && stack.length && stack[stack.length - 1] === depth)) {
      if (c === '}') { stack.pop(); }
      out += c; i++;
      while (i < src.length && src[i] !== '`' && !(src[i] === '$' && src[i + 1] === '{')) {
        if (src[i] === '\\') { out += ' '; i++; }
        out += src[i] === '\n' ? '\n' : ' '; i++;
      }
      if (src[i] === '$') { out += '${'; i += 2; stack.push(depth); continue; }
      out += '`'; i++; continue;
    }
    if (c === '{') depth++;
    if (c === '}') depth--;
    out += c; i++;
  }
  return out;
}

function functions(code) {
  const found = [];
  const re = /function\s*([A-Za-z0-9_$]*)\s*\([^)]*\)\s*\{|([A-Za-z0-9_$]+)\s*[:=]\s*(?:async\s*)?(?:\([^)]*\)|[A-Za-z0-9_$]+)\s*=>\s*\{/g;
  let m;
  while ((m = re.exec(code))) {
    const start = m.index + m[0].length - 1;
    let d = 0;
    let end = start;
    for (; end < code.length; end++) {
      if (code[end] === '{') d++;
      else if (code[end] === '}') { d--; if (d === 0) break; }
    }
    found.push({ name: m[1] || m[2] || '(anonymous)', body: code.slice(start, end + 1) });
  }
  return found;
}

function complexity(body) {
  const kw = (body.match(/\b(if|for|while|case|catch)\b/g) || []).length;
  const ops = (body.match(/&&|\|\||\?\?/g) || []).length;
  const ternary = (body.replace(/\?\?|\?\./g, '').match(/\?/g) || []).length;
  return kw + ops + ternary + 1;
}

const max = Number(process.argv[2] || 10);
const dir = path.resolve(process.cwd(), 'src');
let worst = { cc: 0 };
let failed = false;
for (const file of fs.readdirSync(dir).filter((f) => f.endsWith('.js')).sort()) {
  const code = blank(fs.readFileSync(path.join(dir, file), 'utf8'));
  for (const fn of functions(code)) {
    const cc = complexity(fn.body);
    if (cc > worst.cc) worst = { cc, where: `${file}:${fn.name}` };
    if (cc > max) { console.error(`${file}:${fn.name} has cyclomatic complexity ${cc} (max ${max})`); failed = true; }
  }
}
console.log(`max complexity ${worst.cc}${worst.where ? ` (${worst.where})` : ''}`);
process.exit(failed ? 1 : 0);
