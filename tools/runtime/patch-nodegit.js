// Electron 45 requires an explicit tag when unwrapping v8::External.
// Match the tag used by Nan::New<External> in the pinned nan release.
const fs = require('node:fs');
const path = require('node:path');
const src = path.join(process.argv[2], 'src');
const changes = [];
let count = 0;
for (const name of fs.readdirSync(src).filter(n => n.endsWith('.cc'))) {
  const file = path.join(src, name);
  const original = fs.readFileSync(file, 'utf8');
  const patched = original.replace(
    /(As<External>\(\)|(?:Local<External>|External)::Cast\(\*?info\[0\]\))->Value\(\)/g,
    (_, cast) => {
      count++;
      return cast + '->Value(v8::kExternalPointerTypeTagDefault)';
    });
  if (patched !== original) changes.push([file, patched]);
}
if (count !== 321) throw Error(`Unexpected nodegit External API usage (${count}), review the V8 patch`);
for (const [file, text] of changes) fs.writeFileSync(file, text);
