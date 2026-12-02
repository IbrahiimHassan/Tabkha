const {randomUUID} = require('node:crypto');

function clone(value) {
  if (value == null || typeof value !== 'object' || typeof value.toDate === 'function') return value;
  if (Array.isArray(value)) return value.map(clone);
  return Object.fromEntries(Object.entries(value).map(([key, item]) => [key, clone(item)]));
}

class FakeFirestore {
  data = new Map();
  queue = Promise.resolve();
  doc(path) {
    return {path, id: path.split('/').at(-1), get: async () => this.snapshot(path)};
  }
  collection(path) { return {doc: (id = randomUUID()) => this.doc(`${path}/${id}`)}; }
  async getAll(...refs) { return refs.map(ref => this.snapshot(ref.path)); }
  snapshot(path) {
    const data = this.data.get(path);
    return {exists: data !== undefined, data: () => clone(data)};
  }
  seed(path, data) { this.data.set(path, clone(data)); }
  records(collection) { return [...this.data].filter(([key]) => key.startsWith(`${collection}/`)); }
  writer() {
    const writes = [];
    const apply = (method, ref, data) => { writes.push({method, ref, data}); return writer; };
    const writer = {
      get: async (ref) => { if (writes.length) throw new Error('Read after transaction write'); return this.snapshot(ref.path); },
      getAll: async (...refs) => {
        if (writes.length) throw new Error('Read after transaction write');
        return refs.map((ref) => this.snapshot(ref.path));
      },
      create: (ref, data) => apply('create', ref, data),
      update: (ref, data) => apply('update', ref, data),
      set: (ref, data) => apply('set', ref, data),
      commit: async () => {
        const copy = new Map(this.data);
        for (const {method, ref, data} of writes) {
          if (method === 'create' && copy.has(ref.path)) throw new Error('Already exists');
          if (method === 'update' && !copy.has(ref.path)) throw new Error('Not found');
          copy.set(ref.path, clone(method === 'update' ? {...copy.get(ref.path), ...data} : data));
        }
        this.data = copy;
      },
    };
    return writer;
  }
  batch() { return this.writer(); }
  runTransaction(callback) {
    const result = this.queue.then(async () => {
      const writer = this.writer();
      const value = await callback(writer);
      await writer.commit();
      return value;
    });
    this.queue = result.catch(() => {});
    return result;
  }
}

module.exports = {FakeFirestore};
