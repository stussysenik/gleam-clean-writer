// ============================================================
// HOST: Mutable Subject implementation for Gleam Stream module
// ============================================================

export function createSubject() {
  const subscribers = new Set();
  return {
    next(value) {
      subscribers.forEach(fn => {
        try { fn(value); } catch (e) { console.error(e); }
      });
    },
    subscribe(fn) {
      subscribers.add(fn);
      return { unsubscribe() { subscribers.delete(fn); } };
    },
  };
}

export function next(subject, value) {
  subject.next(value);
}

export function subscribe(subject, callback) {
  return subject.subscribe(callback);
}

export function unsubscribe(sub) {
  if (sub && sub.unsubscribe) sub.unsubscribe();
}

export function mutableCell(initial) {
  return { value: initial };
}

export function getMutable(cell) {
  return cell.value;
}

export function setMutable(cell, value) {
  cell.value = value;
}
