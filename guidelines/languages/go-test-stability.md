# Go Test Stability Guidelines

> **Purpose**: Patterns to prevent flaky tests.

## Dynamic Data Validation

```go
// ❌ Bad: auto-generated ID を期待値に含める
assert.Equal(t, entity.Order{ID: 1, BuyerID: 101}, actual)
// ✅ Good: 動的フィールドは個別検証
assert.Greater(t, actual.ID, 0); assert.Equal(t, 101, actual.BuyerID)
```

## Parallel Safety for Shared Data

```go
// ❌ Bad: 並列テストで共有スライスを sort → race condition
// ✅ Good: コピーしてから操作
cp := slices.Clone(tt.expected)
slices.Sort(cp)
```

## Test Rules

| Rule | Detail |
|------|--------|
| Table-driven tests | Use for multiple cases of the same behavior |
| Parallelization | `t.Parallel()` for tests that share no state (not for tests that share a real DB) |
| Struct comparison | use `go-cmp` |
| Test separation | Separate tests that need a real DB from pure unit tests (build tags or directories) |

## Flaky Test Prevention Checklist

- [ ] No auto-generated IDs (DB auto_increment etc.) in expected values
- [ ] Shared data copied before mutation in parallel tests
- [ ] Time-dependent tests inject a clock
- [ ] Test DB data initialized for each test
