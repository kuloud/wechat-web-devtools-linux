// Exercise the official ASAR wrappers, not the npm build tree.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const config = require('../conf/config.json');
const target = config.electron.urls[process.arch];
const app = path.join(process.argv[2], 'resources/app.asar');
const load = name => require(path.join(app, 'node_modules', name));

async function main() {
  assert.equal(process.versions.electron, target.version);
  assert.equal(process.versions.modules, target.modules);
  assert.equal(process.versions.node, config.node.versions[process.arch]);
  assert.equal(require(path.join(app, 'package.json')).version, config.devtools.version);
  console.log('Electron', target.version, 'ABI', target.modules);
  load('native-keymap');
  load('native-watchdog');
  load('wcc-electron/build/Release/wcc.node');
  load('wcc-electron/build/Release/wcsc.node');
  load('skyline-addon');
  load('sharedMemory/sharedMemory.node');
  load('node-float-pigment-css/float-pigment-css-for-nodejs.node');
  assert.match(load('@swc/core').transformSync('const ok = 1').code, /ok/);
  const git = load('nodegit');
  const repo = await git.Repository.init(path.resolve('repo'), 0);
  assert.equal(repo.isBare(), 0);
  assert.deepEqual(await repo.getStatus(), []);
  const logger = await load('@vscode/spdlog').createRotatingLogger('test', path.resolve('test.log'), 4096, 1);
  logger.info('smoke');
  logger.flush();
  logger.drop();
  assert.match(fs.readFileSync('test.log', 'utf8'), /smoke/);
  const db = new (load('@vscode/sqlite3').Database)(':memory:');
  const row = await new Promise((resolve, reject) =>
    db.get('SELECT 42 AS answer', (err, result) => err ? reject(err) : resolve(result)));
  assert.equal(row.answer, 42);
  await new Promise((resolve, reject) => db.close(err => err ? reject(err) : resolve()));
  const term = load('node-pty').spawn('/bin/sh', ['-c', 'printf pty-ok']);
  let output = '';
  term.onData(data => { output += data; });
  const result = await new Promise(resolve => term.onExit(resolve));
  assert.equal(result.exitCode, 0);
  assert.match(output, /pty-ok/);
  console.log('Runtime smoke tests passed');
}

const timer = setTimeout(() => { throw Error('Native operation timed out'); }, 30000);
main().then(() => clearTimeout(timer), err => {
  console.error(err);
  process.exit(1);
});
