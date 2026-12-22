// npm 11 and pacote consume the Node stream API of tar 7. Keep the adapter
// private to npm until it ships tar 8, which uses Web streams and promises.
const { PassThrough, Readable, Writable } = require("node:stream");
const { buffer } = require("node:stream/consumers");
const { EventEmitter } = require("node:events");
const tar = require("tar");

function extract(options) {
  if (options.file) return tar.extract(options);
  const input = new PassThrough();
  const completion = tar.extract({ ...options, input });
  const output = new Writable({
    write(chunk, encoding, callback) {
      input.write(chunk, encoding, callback);
    },
    final(callback) {
      input.end();
      completion.then(() => {
        output.emit("end");
        callback();
      }, callback);
    },
    destroy(error, callback) {
      input.destroy(error);
      callback(error);
    },
  });
  completion.catch(error => output.destroy(error));
  return output;
}

function create(options, files) {
  const stream = Readable.fromWeb(tar.create(options, files));
  stream.concat = () => buffer(stream);
  return stream;
}

function list(options) {
  const stream = new EventEmitter();
  stream.end = input => {
    tar.listSync({
      input,
      onEntry(entry) {
        const file = Object.assign(new EventEmitter(), {
          path: entry.path, type: entry.type, size: entry.size, mode: entry.mode,
          concat: () => Promise.resolve(Buffer.from(entry.bytes())),
          resume() {},
        });
        if (options.filter && !options.filter(entry.path, file)) return;
        options.onentry?.(file);
        if (file.listenerCount("data")) file.emit("data", Buffer.from(entry.bytes()));
        file.emit("end");
      },
    });
  };
  return stream;
}

module.exports = { x: extract, extract, c: create, t: list, list };
