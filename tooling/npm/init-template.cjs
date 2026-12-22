// npm's init-package-json expects a CommonJS template with these fixed globals.
// Keep arbitrary context keys out of executable source (CVE-2026-127109).
const { readFile } = require("node:fs/promises");
const { createRequire } = require("node:module");
const { dirname, basename } = require("node:path");
const { promisify } = require("node:util");
const { compileFunction } = require("node:vm");
const { read } = require("read");

function prompt(...args) {
  const [label, fallback] = args.filter(arg => typeof arg === "string");
  const transform = args.find(arg => typeof arg === "function");
  const options = args.find(arg => typeof arg === "object");
  return async function () {
    const question = options?.prompt ?? label ?? this.key;
    for (;;) {
      const answer = await read({ prompt: question + ":", default: options?.default ?? fallback });
      try {
        const convert = options?.transform ?? transform;
        const value = convert ? await convert(answer) : answer;
        if (value instanceof Error) throw value;
        return value;
      } catch (error) {
        if (!error.notValid) throw error;
        console.log(error.message);
      }
    }
  };
}

async function resolveFields(fields, context) {
  for (const key of Object.keys(fields)) {
    let value = fields[key];
    while (typeof value === "function") {
      const evaluate = value.length ? promisify(value) : value;
      value = await evaluate.call({ ...context, key });
    }
    if (value && typeof value === "object") await resolveFields(value, context);
    fields[key] = value;
  }
}

module.exports = async function initTemplate(filename, context, { backupFile }) {
  let source;
  try {
    source = await readFile(filename, "utf8");
  } catch (error) {
    if (error.code !== "ENOENT" || !backupFile) throw error;
    filename = backupFile;
    source = await readFile(filename, "utf8");
  }
  const mod = { exports: {} };
  const globals = {
    yes: context.yes, config: context.config, filename: context.filename,
    dirname: context.dirname, basename: context.basename, package: context.package,
    __filename: filename, __dirname: dirname(filename), __basename: basename(filename),
    module: mod, exports: mod.exports, require: createRequire(filename), prompt,
  };
  const run = compileFunction(source, Object.keys(globals), { filename });
  run.apply(globals, Object.values(globals));
  globals.res = mod.exports;
  await resolveFields(mod.exports, globals);
  return mod.exports;
};
