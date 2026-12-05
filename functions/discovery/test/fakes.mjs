// In-memory stand-ins for the parts of the Admin SDK and Gemini that
// summarizeReviews uses, so the tests run with plain `node --test`.

const clone = (v) => (v === undefined ? undefined : structuredClone(v));

class FakeSnapshot {
  constructor(id, data) {
    this.id = id;
    this._data = data;
    this.exists = data !== undefined;
  }
  data() {
    return clone(this._data);
  }
  get(field) {
    return this._data?.[field];
  }
}

class FakeDocRef {
  constructor(db, path) {
    this.db = db;
    this.path = path;
    this.id = path.split('/').pop();
  }
  collection(name) {
    return new FakeCollection(this.db, `${this.path}/${name}`);
  }
  async get() {
    return new FakeSnapshot(this.id, clone(this.db.docs.get(this.path)));
  }
  async set(data, opts) {
    this.db._write(this.path, data, opts);
  }
}

class FakeQuery {
  constructor(db, path, filters = [], order = null, max = Infinity) {
    Object.assign(this, { db, path, filters, order, max });
  }
  where(field, op, value) {
    if (op !== '==') throw new Error(`fake supports == only, got ${op}`);
    return new FakeQuery(this.db, this.path, [...this.filters, [field, value]], this.order, this.max);
  }
  orderBy(field, dir = 'asc') {
    return new FakeQuery(this.db, this.path, this.filters, [field, dir], this.max);
  }
  limit(n) {
    return new FakeQuery(this.db, this.path, this.filters, this.order, n);
  }
  async get() {
    if (this.db.failQueries) throw new Error('query failed');
    const prefix = `${this.path}/`;
    let rows = [...this.db.docs.entries()]
      .filter(([p]) => p.startsWith(prefix) && !p.slice(prefix.length).includes('/'))
      .map(([p, d]) => new FakeSnapshot(p.slice(prefix.length), clone(d)))
      .filter((s) => this.filters.every(([f, v]) => s.get(f) === v));
    if (this.order) {
      const [f, dir] = this.order;
      rows.sort((a, b) => (a.get(f) < b.get(f) ? -1 : a.get(f) > b.get(f) ? 1 : 0) * (dir === 'desc' ? -1 : 1));
    }
    rows = rows.slice(0, this.max);
    return { docs: rows, size: rows.length };
  }
}

class FakeCollection extends FakeQuery {
  constructor(db, path) {
    super(db, path);
  }
  doc(id) {
    return new FakeDocRef(this.db, `${this.path}/${id}`);
  }
}

export class FakeFirestore {
  constructor() {
    this.docs = new Map();
    this.transactions = 0;
    this.failQueries = false;
  }
  collection(name) {
    return new FakeCollection(this, name);
  }
  doc(path) {
    return new FakeDocRef(this, path);
  }
  /** Raw data at [path], for assertions. */
  read(path) {
    return clone(this.docs.get(path));
  }
  seed(path, data) {
    this.docs.set(path, clone(data));
  }
  _write(path, data, opts) {
    const old = this.docs.get(path);
    this.docs.set(path, opts?.merge && old ? { ...old, ...clone(data) } : clone(data));
  }
  /** Reads go to the store; writes are buffered and applied on success. */
  async runTransaction(fn) {
    this.transactions++;
    const writes = [];
    const tx = {
      get: async (ref) => ref.get(),
      set: (ref, data, opts) => writes.push([ref.path, data, opts]),
    };
    const result = await fn(tx);
    for (const [p, d, o] of writes) this._write(p, d, o);
    return result;
  }
}

/** A fake model: returns [answer] (an object is JSON-encoded) or throws. */
export function fakeGemini(answer, { fail = false } = {}) {
  const calls = [];
  return {
    calls,
    async generate(req) {
      calls.push(req);
      if (fail) throw new Error('model down');
      return typeof answer === 'string' ? answer : JSON.stringify(answer);
    },
  };
}

/** Collects log lines instead of printing them. */
export function quietLog() {
  const lines = { warn: [], error: [] };
  return { lines, warn: (m) => lines.warn.push(m), error: (m) => lines.error.push(m) };
}
