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
  collection(path) {
    const query = (filters = [], ordering = [], maximum = Infinity, after) => ({
      doc: (id = randomUUID()) => this.doc(`${path}/${id}`),
      where: (field, op, value) => query([...filters, [field, op, value]], ordering, maximum, after),
      orderBy: (field, direction = 'asc') => query(filters, [...ordering, [typeof field === 'string' ? field : '__name__', direction]], maximum, after),
      limit: (value) => query(filters, ordering, value, after),
      startAfter: (value) => query(filters, ordering, maximum, typeof value === 'string' ? value : value.id),
      get: async () => {
        const scalar = value => typeof value?.toMillis === 'function' ? value.toMillis() : value;
        let rows = this.records(path).map(([key, data]) => ({key, id: key.split('/').at(-1), data}));
        rows = rows.filter(({data}) => filters.every(([field, op, value]) => {
          const a = scalar(data[field]), b = scalar(value);
          return op === '==' ? a === b : op === '<=' ? a <= b : op === '>=' ? a >= b : op === '<' ? a < b : false;
        }));
        const compare = (a, b) => {
          for (const [field, direction] of ordering.length ? ordering : [['__name__', 'asc']]) {
            const av = scalar(field === '__name__' ? a.id : a.data[field]);
            const bv = scalar(field === '__name__' ? b.id : b.data[field]);
            if (av !== bv) return (av < bv ? -1 : 1) * (direction === 'desc' ? -1 : 1);
          }
          return a.id.localeCompare(b.id);
        };
        rows.sort(compare);
        if (after) {
          const cursor = {id: after, data: this.data.get(`${path}/${after}`)};
          rows = rows.filter(row => compare(row, cursor) > 0);
        }
        const docs = rows.slice(0, maximum).map(({key, id}) => ({...this.snapshot(key), id, ref: this.doc(key)}));
        return {docs, size: docs.length, empty: docs.length === 0};
      },
    });
    return query();
  }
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
