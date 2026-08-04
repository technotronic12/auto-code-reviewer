# Frontend Review Rules

Rules for reviewing React/TypeScript frontend code: components, hooks, MobX stores, Material-UI usage, and their tests.
Source: 322 comments by technotronic12 across 34 windward-ltd PRs.

> **Note:** Common rules (types, naming, cleanup, testing basics) are in `REVIEW-RULES-COMMON.md` — always load that file alongside this one.

---

## Component Structure

### R-01: Keep return statements stupid
**Severity:** CRITICAL | **Category:** Structure

Return statements must contain zero logic. Extract all conditionals, mappings, filters, and transformations to named variables above the return.

**Mechanical scan rule** — walk every JSX tree in the `return`. Scan **two** places, not one:
1. **Children** expression containers: `<div>{...}</div>`
2. **Prop values**: `disabled={...}`, `to={...}`, `sx={...}`, `label={...}`

A prop value is not exempt because it is "just a prop" — `disabled={!a || !b || c}` is logic in the return exactly like `{a ? b : c}` is.

Inside each `{...}` — child or prop — only these shapes are allowed:
- A bare identifier: `{items}`, `{label}`, `disabled={isSubmitDisabled}`
- A member access: `{props.title}`, `{user.name}`
- A single negation of one of the above: `disabled={!isValid}`
- A function reference passed as a handler: `onClick={handleClick}`

Everything else is a violation — flag it. Specifically:
- `{items.map(...)}`, `{items.filter(...)}`, any chained method call → extract to `const mappedItems = ...` above
- `{a ? b : c}`, `{cond && x}` → extract to a named `const isXxx = ...; const yyyContent = isXxx ? ... : ...`
- **Compound boolean in a prop** — two or more operands joined by `||` / `&&`, or more than one `!`: `disabled={!isTextValid || !isAcknowledged || isLoading}` → extract to a named `const isConfirmDisabled = ...` above. Name the *concept*, not the operands.
- **String / whitespace / numeric literals**: `{' '}`, `{"text"}`, `{42}` → a `{' '}` spacer means prose and elements are being hand-composed inside the return; extract the whole message-plus-link fragment to a named variable above.
- `{(() => { ... })()}` arrow IIFE → extract to a named function above
- Inline `new X(...)`, object literals, template literals, arithmetic, string concatenation → extract

**A changed line that *worsens* an existing expression counts.** `disabled={!isValid || isLoading}` growing to `disabled={!isValid || !isAcknowledged || isLoading}` is a fresh R-01 finding on that line — the diff touched it, and the PR is what pushed it over the threshold. Do not skip it as "pre-existing".

```tsx
// BAD
return (
  <div>
    {items.filter(i => i.active).map(i => (
      <Card key={i.id} title={i.name.toUpperCase()} />
    ))}
    {isLoading ? <Spinner /> : null}
  </div>
);

// BAD — even a single .map() inline is a violation
return (
  <Select>
    {apps.map(app => <MenuItem key={app.id} value={app.id}>{app.name}</MenuItem>)}
  </Select>
);

// GOOD
const activeItems = items.filter(item => item.active);
const loadingIndicator = isLoading ? <Spinner /> : null;
const menuItems = apps.map(app => (
  <MenuItem key={app.id} value={app.id}>{app.name}</MenuItem>
));

return (
  <div>
    {activeItems.map(item => <Card key={item.id} title={item.name.toUpperCase()} />)}
    {loadingIndicator}
    <Select>{menuItems}</Select>
  </div>
);
```

```tsx
// BAD — compound boolean in a prop value
<Button disabled={!isTextConfirmationValid || !isAcknowledgementSatisfied || isLoading} />

// GOOD — the concept is named, the return just reads it
const isConfirmDeleteDisabled =
  !isTextConfirmationValid || !isAcknowledgementSatisfied || isLoading;

<Button disabled={isConfirmDeleteDisabled} />
```

```tsx
// BAD — {' '} spacer means prose and elements are hand-composed in the return
<Alert>
  <AlertTitle>{TEXT.migrationCheckTitle}</AlertTitle>
  {TEXT.migrationCheckMessage}{' '}
  <Link to={migrationCheckPath}>{TEXT.migrationCheckLinkLabel}</Link>
</Alert>

// GOOD — the composed fragment is named above the return
const migrationCheckPrompt = (
  <>
    {TEXT.migrationCheckMessage} <Link to={migrationCheckPath}>{TEXT.migrationCheckLinkLabel}</Link>
  </>
);

<Alert>
  <AlertTitle>{TEXT.migrationCheckTitle}</AlertTitle>
  {migrationCheckPrompt}
</Alert>
```

> "return should be a stupid return as possible"
> "In general, we try to minimize the logic in `return`. We want the logic to be visible before"
> "consider extracting it out of the return statement, it is better to see all logic above the return"
> "extract to a variable outside return and use it here. we should try and not have logic in the return statement as possible (easier to understand the code flow, return is always stupid)"
> "same here, extract to before return"

---

### R-02: Break long returns into smaller components
**Severity:** CRITICAL | **Category:** Structure

Long JSX returns (~40+ lines) must be split. Each sub-component gets its own file, interface, and test file.

**Mandatory measurement — do not eyeball this.** For every changed `.tsx` containing a `return (`, count the lines from `return (` to its matching `);`. If the count exceeds **40**, flag R-02 as CRITICAL anchored at the `return (` line (or the nearest changed line inside the return, so the comment lands in the diff), and name the specific sections that should become their own files.

**Flag it even when most of the return is pre-existing.** The trigger is: the PR added lines to a return that is now over the threshold. "Only 33 of these 93 lines are mine" is not a defence — the PR made an already-too-long return longer, and the author is the one holding the context to split it. Reviewing only the added lines is how a 40-line return becomes a 200-line return over six PRs, each individually "small".

This is a **separate finding from R-01/R-03.** Extracting one inline conditional block (R-01) does not answer "this whole return is too long" (R-02). Report both when both hold, and make the R-02 comment about total length with a concrete list of extraction candidates.

```tsx
// BAD — 200-line return with inline forms, dialogs, tables
return (
  <div>
    <form>...</form>
    <Dialog>...</Dialog>
    <Table>...</Table>
  </div>
);

// GOOD — each section is its own component in its own file
return (
  <div>
    <AccountForm {...formProps} />
    <ConfirmDialog {...dialogProps} />
    <AccountTable {...tableProps} />
  </div>
);
```

> "this return is waaaaaay too long. Let's break it down to multiple components, each in own file (and own test file)"
> "if I want to edit one of the parts, I must read all of this long return to understand what and where to change"
> "too many returns within returns within returns"

---

### R-03: Each component in its own file
**Severity:** WARNING | **Category:** Structure

Components must live in their own files with their own interfaces and test files. A return-within-a-return is a signal that a sub-component should be extracted.

```
// BAD
src/components/DeleteOrganization/
  DeleteOrganization.tsx        // contains Form, Dialog, and Table inline

// GOOD
src/components/DeleteOrganization/
  DeleteOrganization.tsx
  DeleteOrganization.test.tsx
  components/
    DeleteOrganizationForm.tsx
    DeleteOrganizationForm.test.tsx
    ConfirmDialog.tsx
    ConfirmDialog.test.tsx
```

> "Let's move each component to own file and then update the tests"
> "Each component should have it's own interface (for props)"
> "as this is a return within a return, this indicates that this should have been a separate component"

---

### R-04: Group hook calls together
**Severity:** INFO | **Category:** Structure

All `useState`, `useEffect`, `useMemo`, and custom hooks should be grouped at the top of the component, before any logic.

> "please move all hook calls to the same place (if possible ofc)"

---

### R-05: Extract logic to named functions instead of comments
**Severity:** WARNING | **Category:** Structure

If you need a comment to explain logic, extract it to a function with a descriptive name instead.

```tsx
// BAD
// Check if form can be submitted
const canSubmit = !isLoading && name.length > 0 && selectedOrg !== null;

// GOOD
function canSubmitForm(): boolean {
  return !isLoading && name.length > 0 && selectedOrg !== null;
}
```

> "maybe this logic should be extracted to a function with a meaningful name rather than adding a comment?"

---

## Types & Naming

### R-06: Component return type is JSX.Element
**Severity:** WARNING | **Category:** Types

All functional components must have `JSX.Element` as their return type.

```tsx
// BAD
export default function UserProfile() { ... }

// GOOD
export default function UserProfile(): JSX.Element { ... }
```

> "return type of all components is JSX.Element"
> "let's add return types everywhere, I think we use JSX.Element"

---

### R-07: Extract inline types to interfaces
**Severity:** WARNING | **Category:** Types

Don't use inline object types. Extract to named interfaces. This applies to component props and test helper function parameters. Interface names must be specific — `Props` alone is too generic; name it after the component: `OrganizationFieldProps`, `StatusBadgeProps`, etc. (easier to search, clearer ownership).

```tsx
// BAD — inline type
function StatusBadge({ disabled, reason }: { disabled: boolean; reason: string }) { ... }

// BAD — generic Props name
interface Props { disabled: boolean; reason: string; }

// BAD — test helper inline type
function renderField({ record, isLoading }: { record: Record<string, unknown>; isLoading: boolean }) { ... }

// GOOD
interface StatusBadgeProps {
  disabled: boolean;
  reason: string;
}
function StatusBadge({ disabled, reason }: StatusBadgeProps): JSX.Element { ... }

// GOOD — test helper
interface RenderFieldParams {
  record: Record<string, unknown>;
  isLoading: boolean;
}
function renderField({ record, isLoading }: RenderFieldParams): void { ... }
```

> "we should create interfaces and not use these types inline"
> "let's extract `{ disabled: boolean; reason: string }` to an interface"
> "OrganizationFieldProps (easier to search later if needed)"

---

### R-08: Prefer Type[] over Array\<Type\>
**Severity:** INFO | **Category:** Types

Use the shorthand array syntax.

```ts
// BAD
const items: Array<Item> = [];

// GOOD
const items: Item[] = [];
```

> "we usually do Type[] instead of Array\<Type\>"

---

### R-09: Descriptive variable names for state
**Severity:** WARNING | **Category:** Naming

Boolean state should describe what it tracks. Avoid generic names like `loading` or `loading2`.

```tsx
// BAD
const [loading, setLoading] = useState(false);
const [loading2, setLoading2] = useState(false);

// GOOD
const [isLoadingMongoOrganizations, setIsLoadingMongoOrganizations] = useState(false);
const [isLoadingFronteggOrganizations, setIsLoadingFronteggOrganizations] = useState(false);
```

> "isLoadingMongoOrganizations"
> "isLoadingFronteggOrganizations"

---

### R-10: File and folder naming
**Severity:** WARNING | **Category:** Naming

Component files and folders: `PascalCase`. Utility files: `kebab-case`. Remove redundant suffixes like "Field" from component names.

```
// BAD
src/components/fronteggAccounts/     // lowercase
AddressFields.tsx                     // redundant "Fields" suffix

// GOOD
src/components/FronteggAccounts/     // PascalCase
Address.tsx                           // clean name
```

> "component names (and folders) should start with a capital letter"
> "I think we can remove the Fields/Field suffix from all components"

---

## Code Cleanup

### R-11: Prefer async/await over .then()
**Severity:** INFO | **Category:** Cleanup

Use async/await instead of .then() chains. In hooks, use useEffect with an inner async function.

```tsx
// BAD
useEffect(() => {
  fetchData().then(data => setData(data));
}, []);

// GOOD
useEffect(() => {
  async function loadData(): Promise<void> {
    const data = await fetchData();
    setData(data);
  }
  loadData();
}, []);
```

> "I think you can use a `useEffect` so it will be async... then the code will look much better than this `.then` syntax"
> "async await maybe instead of an old style promise?"

---

### R-12: Question unnecessary hooks
**Severity:** WARNING | **Category:** Cleanup

Question `useMemo`, `useCallback`, and other optimization hooks when there's no clear performance benefit. Apply this **per call site, inline** — every `useMemo`/`useCallback` in the diff is a question to the author at the line, not a single body-level note even if multiple hooks exist.

Flag when ALL of these hold:
- The wrapped computation is a single statement (map/filter, simple object creation, primitive arithmetic, `new Map(...)`/`new Set(...)`)
- The dependency array is small (≤2 deps) and the deps are stable references
- No downstream `React.memo` child or dependency-array consumer relies on referential identity

```tsx
// BAD — trivial transform, no perf benefit, just noise
const linkableApps = useMemo(
  () => apps.filter(app => !!app.loginURL),
  [apps]
);

// GOOD — bare expression, same readability, one less hook
const linkableApps = apps.filter(app => !!app.loginURL);
```

> "why do you need useMemo here?"
> "are you sure we need it?"
> "same here, are you sure we need it?"

---

## Testing

### R-13: Use data-testid for selectors
**Severity:** WARNING | **Category:** Testing

Use `data-testid` attributes for test selectors. Store test IDs as constants.

```tsx
// Component
<Button data-testid={TEST_IDS.SUBMIT_BUTTON}>Submit</Button>

// Test
const submitButton = screen.getByTestId(TEST_IDS.SUBMIT_BUTTON);
```

> "we usually use data-testid for this purpose"
> "let's use data-testid everywhere. also, please use a constant for it"

---

### R-14: Don't test native/third-party components
**Severity:** WARNING | **Category:** Testing

Don't test that MUI inputs store values or that React hooks work. Test YOUR logic only.

```tsx
// BAD — testing native input behavior
fireEvent.change(input, { target: { value: 'test' } });
expect(input.value).toBe('test');

// GOOD — test your logic's effect on the UI
fireEvent.click(submitButton);
expect(mockOnSubmit).toHaveBeenCalledWith(expectedData);
```

> "this test is redundant, you are testing here the actual input implementation (which we didn't implement)"
> "no need to test native components we use, if we didn't implement them we should assume they work"

---

### R-15: Wrap state changes in act()
**Severity:** WARNING | **Category:** Testing

Every action that *genuinely* alters component state in tests must be wrapped in `act()`.

**Caveat — this is not license to add `act()` everywhere.** `act()` is required only to silence a real "wrap in act" warning from an un-awaited state update. Do not wrap `userEvent`/`fireEvent` calls (already act-wrapped internally) or synchronous assertions. Gratuitous `act()`/`waitFor()` is itself a finding — see R-19. When flagging a missing `act()`, point at the specific un-awaited state update causing the warning, not the whole test.

> "shouldn't this be wrapped in `act`? please run all of your tests and make sure that we don't have the 'wrap in act' warning"

---

### R-16: Don't return render result unless used
**Severity:** INFO | **Category:** Testing

If you're not using the return value of `render()`, don't assign it or return it. This applies both to direct calls and to helper functions — if no caller uses the return value, the helper should not return it.

```tsx
// BAD — assigning unused result
const result = render(<Component />);

// BAD — helper returns render result but no caller uses it
function renderComponent(props: Props) {
  return render(<Component {...props} />);
}
renderComponent(props); // return value discarded

// GOOD
render(<Component />);

// GOOD — helper with no return
function renderComponent(props: Props): void {
  render(<Component {...props} />);
}
```

> "I don't think you should return the render result unless you use it"
> "not sure we actually need to return the render result"

---

### R-17: No redundant return types on test callbacks
**Severity:** INFO | **Category:** Testing

Don't add return types to `beforeEach`, `act`, or `it` callbacks — they're redundant.

> "the return types on `before each`, `act`, and, `it` are redundant"

---

### R-18: Tests shouldn't be async unless needed
**Severity:** INFO | **Category:** Testing

Only mark tests as `async` if they actually await something.

> "it shouldn't be async"
> "no need to be async"

---

### R-19: Question unnecessary `waitFor` / `act` / `findBy`
**Severity:** WARNING | **Category:** Testing

Question every `waitFor`, `act`, and `await findBy...` — AI-generated tests reflexively wrap assertions in async ceremony that isn't needed. Only keep them when the thing being asserted genuinely resolves asynchronously (a state update after a promise, a re-render after a fetch). If the value is already present synchronously, use `getBy...` / a plain `expect` and drop the wrapper.

For **every** `waitFor` / `act` / manual promise-flush on a changed line, ask inline whether it's actually needed. Flag especially:
- `await waitFor(() => expect(x).toBeInTheDocument())` where `x` renders synchronously → use `getBy`/`findBy` directly
- `act(async () => { await Promise.all(spy.mock.results...) })` hand-flushing promises → usually `findBy...` already awaits the update
- a `waitFor` whose callback is a single synchronous `expect`

```tsx
// SUSPECT — waitFor around a synchronous assertion
await waitFor(() => expect(getOne).toHaveBeenCalled());
await act(async () => {
  await Promise.all(getOne.mock.results.map(result => result.value));
});
expect(screen.queryByTestId(TEST_ID.resetButton)).not.toBeInTheDocument();

// OFTEN ENOUGH — findBy awaits the settled state, then assert
await screen.findByTestId(TEST_ID.rolesField);
expect(screen.queryByTestId(TEST_ID.resetButton)).not.toBeInTheDocument();
```

> "please check that you actually need these waitFor's, Claude tends to push them without any reason."

---

### R-20: Render wrappers must match the sibling test files
**Severity:** WARNING | **Category:** Testing

When a changed test file introduces or changes a render wrapper — `MemoryRouter` / `HashRouter` / `BrowserRouter`, `AdminContext`, a theme or store `Provider`, a custom `renderWithX` helper — compare it against the other `*.test.tsx` files in the **same directory** (and the repo's shared test utils). If this file is the only one using a different wrapper, ask *"why this wrapper here?"* — one comment at the wrapper line.

Two reasons this matters beyond consistency:
1. **The wrapper can change what the test asserts.** A `HashRouter` makes every link's `href` render as `#/path`; a `MemoryRouter` renders `/path`. A test that asserts `href` is then asserting a property of the wrapper the test itself chose, not of the component.
2. **A shared wrapper is where cross-cutting setup lives.** Diverging silently opts out of it.

Verify before flagging: check what the app actually mounts (e.g. react-admin's `<Admin>` creates a **HashRouter** by default) so the comment asks the right question. A wrapper that mirrors production but diverges from every sibling is still worth a comment — the divergence needs a reason recorded, and if it is the *correct* wrapper, the siblings are the ones that are wrong.

```tsx
// SUSPECT — the only HashRouter in a directory where 4 sibling tests use MemoryRouter
render(
  <HashRouter>
    <DeleteOrganizationConfirmDialog {...defaultProps} />
  </HashRouter>
);
expect(link).toHaveAttribute('href', `#${migrationCheckPath}`);  // '#' comes from the wrapper

// BETTER — match the siblings, or say in the PR why this one differs
```

> "why?" (on a `<HashRouter>` wrapper, where every other test in the repo used `MemoryRouter`)

---

## Quick Reference

| ID | Rule | Severity |
|----|------|----------|
| R-01 | Keep return statements stupid (children **and** prop values) | CRITICAL |
| R-02 | Break long returns into components (measure: >40 lines) | CRITICAL |
| R-03 | Each component in its own file | WARNING |
| R-04 | Group hook calls together | INFO |
| R-05 | Extract logic to named functions | WARNING |
| R-06 | Component return type: JSX.Element | WARNING |
| R-07 | Extract inline types to interfaces | WARNING |
| R-08 | Prefer Type[] over Array\<Type\> | INFO |
| R-09 | Descriptive variable names for state | WARNING |
| R-10 | File and folder naming | WARNING |
| R-11 | Prefer async/await over .then() | INFO |
| R-12 | Question unnecessary hooks | WARNING |
| R-13 | Use data-testid for selectors | WARNING |
| R-14 | Don't test native components | WARNING |
| R-15 | Wrap *genuine* state changes in act() (not gratuitously — see R-19) | WARNING |
| R-16 | Don't return render result unless used | INFO |
| R-17 | No redundant return types on callbacks | INFO |
| R-18 | Tests shouldn't be async unless needed | INFO |
| R-19 | Question unnecessary `waitFor` / `act` / `findBy` | WARNING |
| R-20 | Render wrappers must match the sibling test files | WARNING |

> See also: **REVIEW-RULES-COMMON.md** for C-01 through C-25 (types, naming, cleanup, testing basics)
