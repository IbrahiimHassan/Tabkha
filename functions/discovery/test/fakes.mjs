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
    return field.split('.').reduce((v, k) => (v == null ? undefined : v[k]), this._data);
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
  constructor(db, path, filters = [], order = null, max = Infinity, range = {}) {
    Object.assign(this, { db, path, filters, order, max, range });
  }
  _with(changes) {
    const q = Object.assign(Object.create(FakeQuery.prototype), this, changes);
    return q;
  }
  where(field, op, value) {
    if (op !== '==' && op !== 'in') throw new Error(`fake supports == and in, got ${op}`);
    if (op === 'in' && value.length > 30) throw new Error('in supports at most 30 values');
    return this._with({ filters: [...this.filters, [field, op, value]] });
  }
  orderBy(field, dir = 'asc') {
    return this._with({ order: [field, dir] });
  }
  startAt(v) {
    return this._with({ range: { ...this.range, start: v } });
  }
  endAt(v) {
    return this._with({ range: { ...this.range, end: v } });
  }
  limit(n) {
    return this._with({ max: n });
  }
  async get() {
    if (this.db.failQueries) throw new Error('query failed');
    const prefix = `${this.path}/`;
    let rows = [...this.db.docs.entries()]
      .filter(([p]) => p.startsWith(prefix) && !p.slice(prefix.length).includes('/'))
      .map(([p, d]) => new FakeSnapshot(p.slice(prefix.length), clone(d)))
      .filter((s) => this.filters.every(([f, op, v]) => (op === 'in' ? v.includes(s.get(f)) : s.get(f) === v)));
    this.db.queries.push({ path: this.path, filters: this.filters, order: this.order, range: this.range });
    if (this.order) {
      const [f] = this.order;
      if (this.range.start !== undefined) rows = rows.filter((s) => s.get(f) !== undefined && s.get(f) >= this.range.start);
      if (this.range.end !== undefined) rows = rows.filter((s) => s.get(f) !== undefined && s.get(f) <= this.range.end);
    }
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
    this.queries = [];
  }
  async getAll(...refs) {
    return Promise.all(refs.map((r) => r.get()));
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
