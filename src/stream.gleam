// ============================================================
// STREAM — Minimal RxJS-like reactive primitives via JS FFI
// Gleam is immutable; mutable subscriber lists live in JS.
// ============================================================

import gleam/list
// option module not needed

// Opaque handle to a JS Subject (mutable emitter + subscriber list)
pub type Subject(a)
pub type Subscription

// -- FFI: JS-side mutable subjects --------------------------------
@external(javascript, "../host/subject.mjs", "createSubject")
fn create_subject_js() -> Subject(a)

@external(javascript, "../host/subject.mjs", "next")
fn next_js(subject: Subject(a), value: a) -> Nil

@external(javascript, "../host/subject.mjs", "subscribe")
fn subscribe_js(subject: Subject(a), callback: fn(a) -> Nil) -> Subscription

@external(javascript, "../host/subject.mjs", "unsubscribe")
fn unsubscribe_js(sub: Subscription) -> Nil

// -- PUBLIC API ---------------------------------------------------

/// Create a new Subject (both emitter and observable)
pub fn subject() -> Subject(a) { create_subject_js() }

/// Push a value into the stream
pub fn next(s: Subject(a), value: a) -> Nil { next_js(s, value) }

/// Subscribe with a side-effect callback. Returns unsubscribe handle.
pub fn subscribe(s: Subject(a), on_next: fn(a) -> Nil) -> Subscription {
  subscribe_js(s, on_next)
}

/// Unsubscribe from a stream
pub fn unsubscribe(sub: Subscription) -> Nil { unsubscribe_js(sub) }

/// Transform values through a pure function
pub fn map(s: Subject(a), f: fn(a) -> b) -> Subject(b) {
  let out = subject()
  let _ = subscribe_js(s, fn(v) { next_js(out, f(v)) })
  out
}

/// Only emit values matching predicate
pub fn filter(s: Subject(a), predicate: fn(a) -> Bool) -> Subject(a) {
  let out = subject()
  let _ = subscribe_js(s, fn(v) {
    case predicate(v) { True -> next_js(out, v) False -> Nil }
  })
  out
}

/// Accumulate state over time: (acc, value) -> new_acc
pub fn scan(s: Subject(a), initial: b, reducer: fn(b, a) -> b) -> Subject(b) {
  let out = subject()
  let acc_ref = mutable_cell(initial)
  let _ = subscribe_js(s, fn(v) {
    let new_acc = reducer(get_mutable(acc_ref), v)
    set_mutable(acc_ref, new_acc)
    next_js(out, new_acc)
  })
  out
}

/// Merge multiple subjects into one
pub fn merge(subjects: List(Subject(a))) -> Subject(a) {
  let out = subject()
  list.each(subjects, fn(s) {
    let _ = subscribe_js(s, fn(v) { next_js(out, v) })
    Nil
  })
  out
}

// -- Mutable cell (JS-backed) for scan accumulator ----------------
@external(javascript, "../host/subject.mjs", "mutableCell")
fn mutable_cell(initial: a) -> MutableCell(a)

@external(javascript, "../host/subject.mjs", "getMutable")
fn get_mutable(cell: MutableCell(a)) -> a

@external(javascript, "../host/subject.mjs", "setMutable")
fn set_mutable(cell: MutableCell(a), value: a) -> Nil

pub type MutableCell(a)
