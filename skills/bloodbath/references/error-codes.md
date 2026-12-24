# Checker error codes

Copied from `skills/blood/references/errors.md` in Blood v0.0.22 ([MIT, credit](../THIRD-PARTY.md)). The installed compiler carries its own version's copy in `share/skill/references/errors.md`. Messages that mislead are in [debugging.md](debugging.md).

| Code | Raised when | Fix |
|---|---|---|
| `store_error` | the store refused a read or write | retry, and report it if it repeats |
| `internal_error` | a compiler invariant broke: a Blood bug, not your program | report it with the definition |
| `unsupported_def_kind` | a definition of the wrong kind here (a `test` used by code, a non-layer in `provide`) | use a fn, const, type or layer |
| `unsupported_type` | a type this position or backend does not support | use a scalar, struct, enum, slice, buf or `str` |
| `unsupported_pattern` | a pattern this position does not take | write a variant, literal, binding or `_` |
| `invalid_intrinsic_signature` | an intrinsic declared with a signature other than its own, or used outside `std` | match the documented signature exactly |
| `type_mismatch` | two types in one place disagree | make both sides one type, and give a literal a typed slot |
| `invalid_operator` | an operator a type has no such operator for | use the method or conversion the message names |
| `unknown_field` | a field or enum variant the type does not declare | spell a declared field or variant |
| `missing_struct_field` | a struct or variant literal leaves out a field with no default | write the field, or give it a default |
| `extra_struct_field` | a literal writes a field the type does not declare | delete the field |
| `invalid_index_type` | an index or slice bound that is signed or not an integer | index with `u64` (or `u8`/`u16`/`u32`, which widen losslessly) |
| `invalid_place` | a write or `mut` call on something that is not a place | assign to a local, a field or `v[i]` |
| `cannot_mutate_immutable_borrow` | a write through a read borrow | take `mut` on the parameter, or copy the value first |
| `sealed_field_write` | a write to a sealed field from outside the type's home | add a method in the type's namespace |
| `move_from_index` | moving a value out of an index place | copy it, remove/swap it, or use std.mem.take/replace for owned values |
| `invalid_inout_argument` | a `mut` argument that is not a place | pass a local, a field or `v[i]` |
| `aliased_call_arguments` | two arguments of one call reach the same `mut` root | compute one into a local first |
| `aliased_loop_source` | a loop's source is also written in its body | iterate a copy, or index |
| `use_after_move` | a value used after it was moved | move it once, or copy before the move |
| `region_escape_return` | a slice or view returned out of the `Arena` block that supplies it | return an owned value, or keep the scan inside the block |
| `region_escape_assign` | a slice assigned to a name outside its `Arena` block | bind it inside the block |
| `region_escape_loop_control` | a slice carried out of a loop by `break` or `continue`, or a `break` / `continue` inside a closure or inline closure trying to leave an enclosing loop | carry an owned value, or move the `break` / `continue` out of the closure |
| `worker_violation` | a thread worker takes or returns something that cannot cross a thread | pass scalars or owned values |
| `totality_violation` | a function that may not return does | make every path diverge or return |
| `contract_violation_static` | a trivially broken unsigned `requires` literal/widening bound, a disjoint unsigned `where` range, or a `mut`/`move` use inside a contract clause | fix the law or the call |
| `loop_arity_mismatch` | `continue(..)` passes a different number of state values than the loop holds | pass every state value, in order |
| `loop_break_type_mismatch` | `break` values of different types in one loop | make every `break` one type |
| `for_break_value_without_else` | a `for` yields a value on `break` but has no `else` | add `else`, or bare `break` |
| `loop_fallthrough` | a `loop` branch that neither `continue`s nor `break`s | end every branch in one |
| `infinite_loop_without_type` | a loop that only continues has no exit to give it a type | add an exit (`loop { if done { break } .. }`), or `return` from inside it; no annotation types it |
| `non_exhaustive_match` | a `match` with no arm for a case | cover it, or add `_` |
| `unreachable_match_arm` | an arm an earlier arm already covers | delete it, or reorder |
| `invalid_const_expression` | a `const` initializer that is not a constant expression | use literals, consts and const-callable fns |
| `argument_arity_mismatch` | a call with the wrong number of arguments | match the signature |
| `convention_mismatch` | a parameter's read/`mut`/`move` convention and the argument's disagree | write `mut x`/`move x` at the call, or drop it |
| `linear_copy` | copying a `linear` value | move it, and sink it exactly once |
| `linear_not_consumed` | a `linear` value that is never consumed | pass it on, or close it |
| `service_wiring` | a `provide` whose capability the function cannot hold, or a call with no provider | list it in `needs`, or provide it at a root (`main`, test) |
| `layer_service_mismatch` | a layer provided for a different service | provide a layer of that service |
| `layer_captures_borrow` | a `provide` wiring captures a borrow | give the layer an owned value |
| `missing_provider` | a layer wired in `provide { ... }` needs a service nothing in scope provides | add a layer for that service to the same `provide { ... }`, or declare it in `needs` and provide it one level up |
| `ambiguous_provider` | two providers supply the same service | provide one |
| `provider_cycle` | providers that need each other | remove the cycle |
| `invalid_error_type` | a `fails` entry that is not an error type | name a struct or enum |
| `unhandled_failure` | a failure a `try` or function does not handle or declare | catch it, or add it to `fails` |
| `undeclared_failure` | a `fail` of a type the signature does not name | add it to `fails` |
| `unreachable_catch_arm` | a catch arm for a failure the body cannot raise | delete it, or fix the body |
| `untyped_literal` | a bare literal with no type from its slot, suffix or use | annotate the binding, or write `1u64` |
| `literal_out_of_range` | a literal outside its type's range | widen the type, or fix the value |
| `trait_impl` | a trait used where no impl exists | add `@derive` or an `impl` |
| `derive_attr` | a `@derive` the deriver refuses for this type | read the message; remove only `Clone` or `std.Clone` (keep valid `Copy`; explicit `impl std.Clone` is refused), and follow the diagnostic for other cases |
| `type_argument` | a generic call whose type arguments are missing or ambiguous | write them at the call, or give the value a typed slot |
| `dot_call` | a `.method()` no companion or trait provides | find the method's owner with `blood map --sig` |
| `second_class_closure` | a closure kept in a local or a field | pass the literal directly as a call argument |
| `extern_signature` | an `extern` declaration whose signature the ABI refuses | match the C shape |
| `refutable_let` | a `let` pattern that can miss, with no `else` | add `else`, or use `match` |
| `let_else_falls_through` | a `let ... else` block that does not diverge | end it in `fail`, `break` or `continue` |
| `unbound_name` | a name nothing declares, or a private name outside its home | fix the spelling or the full path |
| `unclosed_delimiter` | a `(`, `[` or `{` with no partner | close it |
| `old_syntax` | a form Blood replaced (e.g. an `as` cast) | write the form the message names |
| `unterminated_string` | a string literal with no closing quote | close it |
| `duplicate_definition` | one name declared twice in a scope | rename or delete one |
| `not_built_yet` | a construct that parses but is not implemented | use the shape the message names |
| `live_view` | a write or move conflicts with a live loan | bind `.clone()`, take `mut`, or restructure |
| `call_aliases` | a call's arguments alias one another | compute into a local first |
| `view_escapes` | a view stored, returned or passed where it outlives its lender | copy it, or return `-> view T` |
| `copy_of_handle` | a copy of a value that holds a reference and is not copyable | move it, or `.clone()` the owning value |
| `mut_place_empty` | a `mut` place is empty when needed or on exit | refill it before use and on every exit |
| `ownership_uncertified` | a definition whose ownership could not be proven | state the copy or move the message names |
| `syntax_error` | the parser could not read the tokens | fix the form at the caret |
| `not_copyable` | a copy of a value that does not copy: `.clone()`/`.to_owned()` of a type parameter with no `std.Clone` bound, or `[x; n]` of a type that is not `std.Copy` | add a `std.Clone` bound, `.clone()` an owning value, or `@derive(Copy)` the type |
| `reserved_copy` | a user method named `copy` | rename it: `copy` and `clone` are the language's |
| `moved_read_param` | moving out of a read parameter | write `move` on the parameter, or copy it |
| `invalid_repr` | a `@repr` the type cannot take | match the shape `@repr` requires |
| `jump_out_of_defer` | a jump out of a `defer` action, including early return via `Option` or `Result` `?` | let the body fall through |
| `effect_kind_mismatch` | a `needs` entry that names something that is not a service | name a service or a service bundle (never a layer, value or plain fn) |
| `loop_move_capture` | a closure in a loop captures a value the loop moves | copy it, or restructure the capture |
| `block_expand` | a `provide`, `defer` or `scope` block whose expansion was refused | read the inner fault |
| `missing_runtime` | the program calls into the runtime and the link found none of it | write the definition as a fn, or move it to a .blood file the build loads |
| `emit` | the build could not emit or link the program (a body gap, a duplicate unit, a failed cc) | read the item and message: fill the named gap, rename the duplicate, or fix the C it names |
| `manifest_refused` | a `package.blood` in the checkout could not be read or is malformed | fix the manifest the item names |
| `typed_hole` | a typed hole (`?N: Type` or `$name`) was reached: the message carries its expected type and in-scope locals | write the value the hole stands for, or run `blood check FILE` |
| `invalid_copy` | a `@derive(Copy)` type declares a field that can never copy (e.g. `str`, `buf<T>` or `Vec<T>`) | drop `Copy` from the derive, or change the field |
| `orphan_impl` | an `impl` defines neither the trait nor an uncovered local head type in this package | move the `impl` into the trait's or type's package, or wrap the foreign type in a local struct |
| `overlapping_impl` | two `impl` blocks of the same trait have unifiable `Self` types | remove or narrow one `impl` so their `Self` types are disjoint |
| `invalid_pattern_guard` | a `match` guard assigns, mutates, moves, defers, fails or calls a function with `needs` | keep the guard pure and read-only; move the effect into the arm body |
| `test_engine_unavailable` | the selected engine cannot run this test | drop `--engine` to let the runner choose, or use `--engine vm` for tape and fiber tests |
| `blanket_impl` | a blanket `impl<T> Trait for T` (bounded or not) is declared; it would overlap every other impl of the trait | write a helper `fn Trait.helper<T: Bound>(x: T)` or a default trait method; `impl<T> Trait for Vec<T>` keeps a head and is fine |
| `privacy_violation` | code outside a type's package, namespace or realm constructs, matches or calls a `priv` or `linear` sealed member | use a `pub` constructor or helper in the type's own home namespace |
| `sealed_field_read` | a private field read without the declaring package's authority or the std/compiler bridge | read it through a `pub` method in the type's namespace |
| `dbg_in_external` | an external dependency calls `dbg` or `std.dbg` | remove the debug call, or accept `needs { std.Log }` and log through `std.Log` |
