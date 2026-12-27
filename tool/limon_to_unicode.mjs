// បម្លែងបញ្ជីអក្សរ Limon (JSON) ពី stdin ទៅជា Khmer Unicode ក្នុង stdout។
// ត្រូវការ៖ npm install --prefix build/limon khmer-unicode-converter
import { createRequire } from 'node:module';
import { pathToFileURL } from 'node:url';
import fs from 'node:fs';

const require = createRequire(pathToFileURL(process.cwd() + '/build/limon/'));
const entry = require.resolve('khmer-unicode-converter');
const { convertLegacyToUnicode } = await import(pathToFileURL(entry));
const lines = JSON.parse(fs.readFileSync(0, 'utf8'));
process.stdout.write(
  JSON.stringify(lines.map((line) => convertLegacyToUnicode(line, 'limon'))),
);
