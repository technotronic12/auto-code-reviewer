# Common Review Rules

Rules that apply to **all code** — backend and frontend alike. Always loaded alongside the domain-specific rule files.
Source: 322 comments by technotronic12 across 34 windward-ltd PRs.

---

## Severity Levels

| Level | Meaning | Action |
|-------|---------|--------|
| **CRITICAL** | Must fix before merge | Block PR |
| **WARNING** | Should fix, may approve with comment | Request changes |
| **INFO** | Nice to have, suggestion | Comment only |

---

## Types & Naming

### C-01: Interface names should not start with "I"
**Severity:** WARNING | **Category:** Types

Don't prefix interface names with `I` unless it is the established convention in the project you're working on. Check the existing codebase first — if the project consistently uses `I` prefix (e.g. `IConsumer`, `IMSKConsumerOptions`), follow that convention. Otherwise, use plain names.

```ts
// BAD — in a project that doesn't use I prefix
interface IUserConfig { ... }
interface IDeleteRequest { ... }

// GOOD — plain descriptive name
interface UserConfig { ... }
interface DeleteOrganizationRequest { ... }

// ALSO GOOD — if the project already uses I prefix consistently
interface IUserConfig { ... }  // matches existing IConsumer, IMSKConsumerOptions, etc.
```

> Check existing interfaces in the project before suggesting a name. Follow the established pattern.

---

### C-02: Avoid `any` — ask why
**Severity:** WARNING | **Category:** Types

Question every `any`. If a parameter needs `any`, there should be an explicit justification. For catch blocks, `error: any` is acceptable since we assume errors are Error objects, not strings or primitives.

> "why any?"
> "why any[]?"
> "error: any because neither we nor libraries throw strings or other primitives as errors"

---

### C-03: Descriptive variable names — no abbreviations, no lifecycle noise, no synonym redundancy
**Severity:** WARNING | **Category:** Naming

Use full, descriptive names. No single-letter variables except in trivial lambdas. Avoid three common naming anti-patterns:

**1. Abbreviations**
```ts
// BAD
const acc = accounts.find(a => a.id === id);
// GOOD
const account = accounts.find(account => account.id === id);
```

**2. Lifecycle/provenance prefixes in parameter names** — parameters should say what the data IS, not how it was obtained or its history.
```ts
// BAD — "migrated" is how the IDs were obtained, not what they are
async function createGroupWithUsers(organization, migratedFronteggUsersIds) { ... }

// GOOD — just describe the data
async function createGroupWithUsers(organization, fronteggUsersIds) { ... }
```

**3. Synonym redundancy in identifiers** — don't use two words that mean the same thing in the same name.
```ts
// BAD — "app" and "application" are synonyms; pick one
function getMongoAppByFronteggApplicationId(applicationId) { ... }

// GOOD
function getMongoApplicationByFronteggId(applicationId) { ... }
```

**4. Test mock variable names** — mock variables follow the same rules: no abbreviations, no generic names. The name should describe what the mock represents.
```ts
// BAD — abbreviated
const mockReq = { wwExecutionContext: { user: { ... } } };
// GOOD — full descriptive name
const mockRequestContext = { wwExecutionContext: { user: { ... } } };

// BAD — too generic, says nothing about the shape
const mockData = { organizationId: '123', organizationName: 'Acme' };
// GOOD — describes what this data represents
const mockCreateDeleteOrganizationInput = { organizationId: '123', organizationName: 'Acme' };
```

**5. Map/collection names must state "from what → to what"** — a `Map` variable named `usersMap` or `accessorsMap` is too vague. State what keys map to what values, so the reader understands the data structure without inspecting the code.
```ts
// BAD — "map of what?"
const usersMap = new Map(users.map(user => [user.id, user]));
const existingPermissions = new Map();  // unclear what keys/values are

// GOOD — name conveys the key→value relationship
const userById = new Map(users.map(user => [user.id, user]));
const permissionByResourceAndAccessor = new Map();  // key: "resourceId:accessorId", value: role
```

> "no need to shorten, use `account` instead of `acc`"
> "firstOrganization, secondOrganization is better than a,b"
> "I don't like having here 'migrated' — createGroupWithUsers should probably just get userIds not migratedUserIds"
> "you have app and application both in the same name which is weird"
> "mockRequestContext?"
> "maybe something better than mockData?"
> "map of what? name should be clear intent (what and more importantly why), not the actual implementation details"
> "map from what to what?"

---

## Code Cleanup

### C-04: Remove comments — code must explain itself
**Severity:** WARNING | **Category:** Cleanup

Remove comments. This applies to **production code, test files, and mock/fixture files alike** — not just production. A comment is a code smell: **if a comment is needed, it means the code isn't clear enough.** Fix the code, don't annotate it — extract logic to a descriptively-named function, rename a variable to say what it holds, or simplify the expression until the comment is redundant.

**There is NO "explains the WHY / business rationale" exception.** A comment explaining *why* a branch exists (e.g. `// SSO users have no Frontegg password, so hide the section`) is still a comment — the rationale belongs in a well-named function (`shouldHideResetSection`), the commit message, or the PR description, not inline. Do not downgrade or wave these through as "defensible" — they are WARNING findings.

**Flag each distinct comment block as its own finding** — a multi-line `//` or `/* */` comment is ONE finding (anchor it at the first line), not one per line. Do NOT consolidate *separate* comments into a single note — each distinct comment needs its own actionable finding, but do NOT explode one comment into many.

```ts
// BAD — WHY comment inline
// The reset link only matters for password users; SSO users authenticate via their IdP.
if (isLoading || isSSO) {
  return null;
}

// GOOD — the name carries the rationale, no comment needed
if (isLoading || isResetLinkIrrelevant) {
  return null;
}
```

```ts
// BAD — comment in a test / mock file
// user-1 is federated in account-1's SSO config, so they count as an SSO user
const mockSSOUser = mockFronteggUsers[0];

// GOOD — encode the fact in the name
const mockFederatedSSOUser = mockFronteggUsers[0];
```

> "please remove all comments"
> "remove, the code should explain all these comments. if they are needed, it means the code is not clear enough."
> "remove comment and make the code simpler"
> "remove, code should explain those" (on a mock file)
> "maybe this logic should be extracted to a function with a meaningful name rather than adding a comment?"

---

### C-05: Extract magic strings to constants
**Severity:** CRITICAL | **Category:** Cleanup

Strings used in multiple places must be extracted to named constants and reused in both production code and tests.

```ts
// BAD
throw new Error('Account already exists');
// test:
expect(error.message).toBe('Account already exists');

// GOOD
export const ACCOUNT_ALREADY_EXISTS = 'Account already exists';
throw new Error(ACCOUNT_ALREADY_EXISTS);
expect(error.message).toBe(ACCOUNT_ALREADY_EXISTS);
```

> "let's extract string and reuse everywhere"
> "let's extract those errors to a const and reuse them both in prod and tests"

---

### C-06: No new .js files (TypeScript projects only)
**Severity:** CRITICAL | **Category:** Cleanup

All new files must be TypeScript (.ts or .tsx). If modifying a .js file significantly, convert to .ts.

**Applies only when the project supports TypeScript.** Before flagging, check for `tsconfig.json` in the repo root. If it exists, the project supports TS and new files should be `.ts`. If there is no `tsconfig.json`, the project is JS-only and new `.js` files are expected — do NOT flag.

> "please, do not add new `.js` files. We have Typescript now."

---

### C-07: Import ordering and absolute paths
**Severity:** INFO | **Category:** Cleanup

External imports first, then internal. Use absolute imports with `/` prefix. No linebreaks between imports within a group.

```ts
// BAD
import { helper } from '../../utils/helper';
import express from 'express';

// GOOD
import express from 'express';

import { helper } from '/utils/helper';
```

```tsx
// BAD (frontend)
import { helper } from '../../utils/helper';
import React from 'react';

// GOOD (frontend)
import React from 'react';
import { Button } from '@material-ui/core';

import { helper } from '/utils/helper';
```

> "let's sort imports so external imports are on top and internal are on the bottom"
> "let's prefix all imports with `/`"
> "no need to add linebreak between imports"

---

### C-08: Linebreak formatting — before `if` and between logical sections
**Severity:** WARNING | **Category:** Cleanup

Add a linebreak before `if` statements **only when there is code above the `if`** — this makes branching points easy to spot when scanning vertically. Do NOT add a linebreak when the `if` is the first statement in a function, block, or expression body (no preceding code = no linebreak needed). Also add a linebreak before `expect` in tests (exception: two-liner tests). Remove redundant consecutive linebreaks. No linebreaks between imports within the same group.

Also add linebreaks between **logical sections** within a function body. A "section" is a group of related declarations (e.g., all `useState` calls, then a blank line, then all derived values from hooks, then computed/transformed values). This distinguishes "simple declarations" from "calls that execute logic or derive state."

```ts
// BAD — if blends into surrounding code
const voiId = voi.id.toString();
if (!voisAccessorsMap.has(voiId)) {
  voisAccessorsMap.set(voiId, []);
}

// GOOD — linebreak above if makes the branch visually distinct
const voiId = voi.id.toString();

if (!voisAccessorsMap.has(voiId)) {
  voisAccessorsMap.set(voiId, []);
}

// GOOD — if is first in the function body: no linebreak needed
function processItem(item: Item): void {
  if (!item.isValid) {
    return;
  }
  doSomething(item);
}

// GOOD — if is first inside a block (e.g. useEffect callback): no linebreak needed
useEffect(() => {
  if (!planIds.length) {
    return;
  }
  fetchData();
}, [planIds]);
```

```tsx
// BAD — all declarations clumped together, hard to see what's state vs derived
const [expanded, setExpanded] = useState(false);
const { features } = usePlansWithFeatures(expanded ? planIds : []);
const summaryText = getSummaryText(expanded, features.length);

// GOOD — blank line between useState declarations and hook calls
const [expanded, setExpanded] = useState(false);

const { features } = usePlansWithFeatures(expanded ? planIds : []);
const summaryText = getSummaryText(expanded, features.length);
```

> "linebreak above if"
> "linebrak above if"
> "return above expect (I make an exception when the test is a two-liner)"
> "redundant linebreak"
> "linebreak will help distinguishing between the const declarations and the function"

---

## Testing

### C-09: Extract common setup to beforeEach
**Severity:** CRITICAL | **Category:** Testing

When multiple tests share setup (mocks, stubs, renders) **or the same execution call**, extract to `beforeEach`. Group related tests under `describe`. This applies to mock setup AND to the function-under-test call when multiple tests invoke the same call and then assert different aspects of the result.

**A pre-existing `beforeEach` does NOT mean C-09 is satisfied.** Check the `it` bodies too: if a `render(...)` / `renderX()` helper call or the function-under-test call is repeated in ≥2 `it` blocks, it still belongs in `beforeEach` — even when a `beforeEach` already exists for other setup (mock resets, `useNotify` wiring). Extracting the render helper to a named function is not enough; the *call* to it must move into `beforeEach`. Flag this even when only the invocation (not the setup) is duplicated.

```ts
// GOOD (backend) — mock setup in beforeEach
describe('when service returns data', () => {
  beforeEach(() => {
    jest.spyOn(Service, 'get').mockResolvedValue(mockData);
  });
  it('returns formatted result', async () => { ... });
  it('caches the response', async () => { ... });
});
```

```ts
// BAD — same execution call repeated in every test
it('should have correct status', async () => {
  const actual = await controller.create(mockInput, mockReq);
  expect(actual.status).toBe('pending');
});
it('should have empty confirmations', async () => {
  const actual = await controller.create(mockInput, mockReq);
  expect(actual.confirmations).toEqual([]);
});

// GOOD — execution call extracted to beforeEach
let actualDeletion;
beforeEach(async () => {
  actualDeletion = await controller.create(mockInput, mockReq);
});
it('should have correct status', () => {
  expect(actualDeletion.status).toBe('pending');
});
it('should have empty confirmations', () => {
  expect(actualDeletion.confirmations).toEqual([]);
});
```

```tsx
// GOOD (frontend)
describe('DeleteOrganizationForm', () => {
  beforeEach(() => {
    render(<DeleteOrganizationForm {...defaultProps} />);
  });
  it('renders the form', () => { ... });
  it('shows validation errors', () => { ... });
});
```

> "let's extract to a beforeEach, you can combine under a describe if needed"
> "consider grouping these tests under a describe and do this rendering in a beforeEach"
> "extract the rendering and the confirmButton lookup to a beforeEach"
> "then, you can extract `const organizationDeletion = await controller.create(mockData, mockReq);` to beforeEach"
> "extract to a beforeEach" (on a repeated `renderButton()` call, where a `beforeEach` for mock resets already existed)

---

### C-10: Extract and reuse test data with mock prefix
**Severity:** CRITICAL | **Category:** Testing

No duplicate data across tests. Shared values at describe-level with `mock` prefix. Return values use `actual` prefix — and make the name descriptive: `actualUser`, `actualConfig` — not just `actualResult`.

**Casing**: Use camelCase for mock variables (`mockUserId`, `mockOrgName`). UPPER_CASE is reserved for production constants only — not for test fixtures.

```ts
// BAD — UPPER_CASE for mock values
const MOCK_USER_ID = aUserId;
const MOCK_USERNAME = aUsername;
const MOCK_ORG_ID = vmsAndComplianceOrgId;

// GOOD — camelCase with mock prefix
const mockUserId = aUserId;
const mockUsername = aUsername;
const mockOrgId = vmsAndComplianceOrgId;

const mockUserRequest = { name: 'test-user', role: 'admin' };

it('creates user', async () => {
  const actualUser = await create(mockUserRequest);
  expect(actualUser.name).toBe(mockUserRequest.name);
});
```

> "some fields can be extracted to some mockBaseOrganization or similar"
> "extract and reuse both in prod and tests"
> "we usually use UPPER_CASE for production constants that don't change. For mocks, prefer using `mockUserId`, `mockUsername`, etc"

---

### C-11: Rename generic `result` to descriptive names
**Severity:** WARNING | **Category:** Testing

Never use `result`. Use a descriptive name with the `actual` prefix that reflects what was returned: `actualUser`, `actualFronteggApplicationIds`, `actualConfig`.

> "let's rename result to something more descriptive, here and everywhere"
> "`const createdUser` or `const actualUser`. same everywhere"

---

### C-12: Remove unnecessary test timeouts
**Severity:** WARNING | **Category:** Testing

Question every `timeout` in test blocks.

> "do we need this timeout? here and everywhere"

---

## Error Handling

### C-13: Avoid try-catch — question every try-catch block
**Severity:** WARNING | **Category:** Error Handling

Question every try-catch. In most cases, errors should propagate to the caller or to a centralized error handler. Wrapping code in try-catch often hides bugs, swallows context, or leads to silent failures. Only catch when you have a specific recovery strategy.

```ts
// BAD — catches and re-throws with less context
async function getUser(id: string): Promise<User> {
  try {
    return await userDal.findById(id);
  } catch (error) {
    throw new Error('Failed to get user');
  }
}

// GOOD — let it propagate, the caller or error middleware handles it
async function getUser(id: string): Promise<User> {
  return userDal.findById(id);
}

// OK — catching for a specific recovery strategy
async function getOrCreateUser(id: string): Promise<User> {
  const existing = await userDal.findById(id);
  if (!existing) {
    return userDal.create({ id });
  }
  return existing;
}
```

> "why do we need the try-catch here?"
> "let it throw — the error middleware will handle it"

---

### C-14: Don't explicitly `return undefined`
**Severity:** WARNING | **Category:** Cleanup

Use a bare `return;` or omit the return entirely. Explicitly returning `undefined` adds noise without meaning.

```ts
// BAD
function findUser(id: string): User | undefined {
  const user = users.get(id);
  if (!user) {
    return undefined;
  }
  return user;
}

// GOOD
function findUser(id: string): User | undefined {
  const user = users.get(id);
  if (!user) {
    return;
  }
  return user;
}

// ALSO GOOD — simpler
function findUser(id: string): User | undefined {
  return users.get(id);
}
```

> "no need to explicitly return undefined"
> "just `return;` or omit"

---

## Testing (continued)

### C-15: `it.each` — 2-3 params max, no `if` inside test body
**Severity:** WARNING | **Category:** Testing

Use `it.each` only when all cases share the exact same assertion flow with 2-3 varying parameters. If you need an `if` statement inside the test body, split into separate `it` blocks instead — conditional logic inside a parameterized test hides what's actually being tested.

```ts
// BAD — if statement inside it.each
it.each([
  ['admin', true, 'granted'],
  ['viewer', false, undefined],
])('should handle %s role', (role, hasAccess, expectedResult) => {
  const result = checkAccess(role);
  if (hasAccess) {
    expect(result).toBe(expectedResult);
  } else {
    expect(result).toBeUndefined();
  }
});

// GOOD — separate tests for different assertion flows
it('should grant access for admin role', () => {
  expect(checkAccess('admin')).toBe('granted');
});

it('should deny access for viewer role', () => {
  expect(checkAccess('viewer')).toBeUndefined();
});

// GOOD — it.each for same assertion flow, 2 params
it.each([
  ['admin', 'granted'],
  ['editor', 'granted'],
  ['superadmin', 'granted'],
])('should grant access for %s role', (role, expected) => {
  expect(checkAccess(role)).toBe(expected);
});
```

> "let's not use it.each here — the test cases have different assertion flows"
> "if you need an if inside the test, split it"

---

## Naming (continued)

### C-16: File type suffixes — formatter, helper, utils, service
**Severity:** INFO | **Category:** Naming

Use the correct file suffix to indicate the file's role and dependency profile:

| Suffix | Meaning | Dependencies |
|--------|---------|-------------|
| `*.formatter.ts` | Pure data transformation | None — pure functions only |
| `*.helper.ts` | Infrastructure-dependent logic | May depend on DB, HTTP, external services |
| `*.utils.ts` | Pure utility functions | None — generic reusable utilities |
| `*.service.ts` | Infrastructure service | Depends on DAL, external APIs, other services |

```
// BAD — helper that has no infrastructure dependencies
src/helpers/date.helper.ts  // only does pure date formatting

// GOOD — it's a formatter (pure function)
src/formatters/date.formatter.ts

// BAD — service-level logic in a helper
src/helpers/kafka.helper.ts  // creates Kafka producers, connects to brokers

// GOOD — it's a service (infrastructure-dependent)
src/services/kafka.service.ts
```

> "this is a pure transformation — should be a formatter, not a helper"
> "this connects to infrastructure — it's a service, not a helper"

---

### C-17: Schema/Model naming — singular PascalCase, plural snake_case collections
**Severity:** WARNING | **Category:** Naming

Schema and model names should be singular PascalCase. Collection names should be plural snake_case.

```ts
// BAD
const UsersSchema = new Schema({ ... });
const usersModel = model('users', UsersSchema);

// GOOD
const UserSchema = new Schema({ ... });
const UserModel = model('User', UserSchema);
// collection name (auto or explicit): 'users' or 'user_profiles'

// BAD — plural model name
export const OrganizationsModel = model('Organizations', OrganizationsSchema);

// GOOD — singular model name
export const OrganizationModel = model('Organization', OrganizationSchema);
```

> "schema name should be singular — `UserSchema`, not `UsersSchema`"
> "model names are singular PascalCase, collection names are plural snake_case"

---

### C-18: Extract intermediate variables from complex chains
**Severity:** WARNING | **Category:** Cleanup

When building a value through chained operations (spread + sort, filter + map, etc.), break the chain into named intermediate steps. This makes each step readable in isolation and gives the intermediate collection a searchable name.

```ts
// BAD — two transformations in one line; hard to scan what's happening
const features = [...aggregatedFeatureByKey.values()].sort((a, b) =>
  a.feature.name.localeCompare(b.feature.name)
);

// GOOD — name the unsorted collection first, then sort it
const allFeatures = [...aggregatedFeatureByKey.values()];
const features = allFeatures.sort((a, b) =>
  a.feature.name.localeCompare(b.feature.name)
);
```

> "extract to a meaningful variable so it will be easy to understand what happens here"

---

### C-19: Simplify deeply nested conditional blocks
**Severity:** WARNING | **Category:** Cleanup

When a block has more than two levels of nested `if` statements, it's a signal to simplify. Use early returns, combine conditions, or extract the block to a function. Deep nesting makes it hard to understand what each branch does without holding the entire tree in your head.

```ts
// BAD — three levels of nesting
for (const plan of plans) {
  for (const feature of plan.features ?? []) {
    const existing = map.get(feature.key);
    if (existing) {
      if (!existing.planNames.includes(plan.name)) {
        existing.planNames.push(plan.name);
      }
    } else {
      map.set(feature.key, { feature, planNames: [plan.name] });
    }
  }
}

// GOOD — flatten with early return / combine conditions
for (const plan of plans) {
  for (const feature of plan.features ?? []) {
    const existing = map.get(feature.key);

    if (!existing) {
      map.set(feature.key, { feature, planNames: [plan.name] });
      continue;
    }

    if (!existing.planNames.includes(plan.name)) {
      existing.planNames.push(plan.name);
    }
  }
}
```

> "this block is unreadable, lets make it clearer"

---

### C-20: Reuse shared mock providers — don't redefine domain fixtures locally
**Severity:** WARNING | **Category:** Testing

When a test file creates a local fixture for a domain (`User`, `Account`, `Organization`, etc.) that already has a shared mock provider in `tests/mocks/` (or `src/tests/mocks/`), **import from the shared file** instead of redefining. Local redefinition forces a search-and-edit across the repo whenever the underlying type gains a field.

The prefetch in Step 3.5 (`sharedMocks`) provides the list of available providers. For each changed test file, cross-reference the entities being mocked against `sharedMocks` and flag any local redefinition that has a shared equivalent.

```ts
// BAD — local redefinition of an entity that has a shared provider
// (src/tests/mocks/frontegg-accounts.mock.ts already exists)
const mockBaseAccount = {
  id: 'acc-1',
  name: 'Acme',
  applications: [{ id: 'app-1' }, { id: 'app-2' }],
  ssoConfigurations: [...],
};

// GOOD — import from the shared mock
import { mockFronteggAccounts } from 'tests/mocks';
const [mockAccount] = mockFronteggAccounts;
```

If no shared mock exists for the domain yet, suggest creating one — the comment should call out both the duplication *and* the missing provider, e.g. *"if no shared mock exists, please add one to `tests/mocks/` and start reusing"*.

> "please don't add new account mocks. I think we should have mocks for users/accounts in the codebase. if not, please add and lets start reusing those (think about it, if we add a new field to the user, we will need to search for user mocks all over the project and edit them)"

---

### C-21: Question every mock — don't mock what you can leave real
**Severity:** WARNING | **Category:** Testing

Question every `vi.mock` / `jest.mock` (and `vi.spyOn` used to stub) — the same way C-13 questions every `try-catch`. A mock is only justified when the real thing is a genuine boundary (network, timers, a module with side effects on import) or is impossible to drive in a test. Mocking a module that would work fine unmocked adds setup noise, couples the test to implementation, and hides real integration breakage. AI-generated tests over-mock by reflex — challenge each one.

For **every** `vi.mock(...)` / `jest.mock(...)` on a changed line, ask inline: *"are you sure we need to mock this?"* — one comment per mock. Flag especially when the mocked module is a pure util, a component the test renders, or something already covered by a shared test provider (e.g. `mockDataProvider`).

```ts
// SUSPECT — mocking a pure util the test could just call
vi.mock('utils/common.util', () => ({ fetch: vi.fn() }));

// SUSPECT — mocking react-admin wholesale to stub one hook
vi.mock('react-admin', async () => {
  const actual = await vi.importActual<typeof import('react-admin')>('react-admin');
  return { ...actual, useNotify: vi.fn() };
});

// OFTEN BETTER — drive the real thing, assert on observable behavior
```

> "are you sure we need to mock it?"
> "same questions about the two mocks in this file also"

---

### C-22: Question every type assertion — `as` and `!`
**Severity:** WARNING | **Category:** Types

Question every `as X` cast and every non-null assertion (`!`) — the same way C-13 questions every `try-catch` and C-21 questions every mock. A cast is a claim the compiler **cannot verify**; a `!` silences exactly the null-safety diagnostic the compiler just raised. Both are the top smell in a TypeScript-version bump or any "fix the type errors" PR, because they suppress real findings instead of resolving them.

For **every** `as` / `!` on a changed line, ask inline: *"why the cast?"* — **one comment per occurrence, never consolidated** (do NOT roll them into a single "assertions remain" note, even when the PR description already justifies them — a well-argued writeup must not lower per-finding scrutiny). Push for the specific alternative:

| Situation | Better than a cast |
|-----------|-------------------|
| Wrong declaration upstream | Fix the declaration (e.g. `vesselId: Maybe<string>`), which deletes casts at every call site |
| Truthy/falsy value cast to `boolean` | `Boolean(x)` — not `x as boolean` |
| Inline `as T` on a built value | Extract a typed variable: `const jobs: Array<T> = ...` |
| `!` on a value that "is always set" | Assert once at the source where the value is built, or narrow with a guard |
| A cast that **lies** (`as string[]` on a `(string \| undefined)[]`) | Flag hardest — the asserted type is not the real type |

```ts
// SUSPECT — cast hides that the array can contain undefined
new Set(config.areaTypes?.flatMap(t => map.get(t)?.map(({ id }) => id)) as string[]);

// SUSPECT — expression isn't actually boolean
return (isBaseFiltered && inAreaTypes) as boolean;   // → Boolean(isBaseFiltered && inAreaTypes)

// SUSPECT — inline cast on a mapped result
return actions.map(a => ({ ... })) as Array<VesselRiskCalculatorJob>;  // → typed const instead
```

> "why do we need `as string` here?"
> "Set is not string[]"
> "Boolean(isBaseFiltered && inAreaTypes)"
> "this seems redundant, vesselId should be set as string... assert `vesselId!` ... or maybe even in an earlier place where we build deleteActions"
> "consider extracting this one to a variable with a type instead of casting"
> "can we do something better here?"

---

### C-23: No redundant optional — `?` and `Maybe`/`| undefined` together
**Severity:** INFO | **Category:** Types

`?:` already adds `| undefined`. Combining it with `Maybe<T>` (`T | null`) or `| undefined` is redundant noise — pick one. And when you catch a redundant-optional, question whether the field is *actually* nullable at runtime: often the real fix is to look at the data and make it non-optional, not to pile on modifiers.

```ts
// BAD — doubly optional
vesselId?: Maybe<string>;   // ? gives undefined, Maybe gives | null

// GOOD — one of:
vesselId?: string;          // if it can be absent
vesselId: Maybe<string>;    // if it's always present but nullable
vesselId: string;           // if the data always has it — verify first
```

> "I think `Maybe` is redundant, `?` indicates exactly that. Can we please look at the data and check if we always have vesselId or not? I think it will be easy to verify, no?"

---

### C-24: Question changes to fixture DATA, not just its type
**Severity:** WARNING | **Category:** Testing

Do NOT treat `__mocks__/` and `*.mock.ts` files as automatically clean. When a **value** in a fixture changes — a field renamed (`_id` → `id`), a property dropped (`createDate`), an array collapsed to a scalar — ask *"why the data change, and is the fixture still valid?"* A fixture edit made only to satisfy the compiler can silently drift the test away from the real data shape it's meant to represent.

Flag the **value** change (one comment per changed fixture block), separately from any C-04 comment finding in the same file.

```ts
// SUSPECT — was the field really wrong, or did we just rename it to pass tsc?
-  _id: '641896f5...',
+  id: '641896f5...',
-  createDate: '2023-03-20T18:37:11.753+02:00',
```

> "are you sure it is ok? why do we do the change?"

---

### C-25: A tooling bump needs a build/CI guard against regression
**Severity:** WARNING | **Category:** Cleanup

When a PR bumps a compiler or linter (`typescript`, `eslint`, `@typescript-eslint/*`) in `package.json` **and** fixes a batch of errors it exposed, check that a guard exists so the same class of error can't creep back: a `typecheck` / `tsc --noEmit` (or `lint`) step wired into the build or CI. If none exists, flag it — the errors accumulated invisibly precisely because nothing enforced the check.

Note ordering: a check belongs *before* the build, not in a `prebuild` hook when `prepublish` already runs `rimraf lib && build`.

```jsonc
// package.json — bump present, but no typecheck script/CI step → flag
"typescript": "^5.9.3",
"scripts": { "build": "babel src --out-dir lib" }   // add "typecheck": "tsc --noEmit"
```

> "lets add `npx tsc --noEmit` (or similar) to the build command so we will catch TS errors on build time and not allow any more TS errors creeping up on us here."

---

### C-26: Push the caller's guard into the callee — and pass the object, not its fields
**Severity:** WARNING | **Category:** Structure

When a call site wraps a function in a conditional that exists only to protect that function from an absent input, the guard belongs **inside** the function. Every caller repeating the same null-check is the same logic duplicated N times, and the function's signature is lying — it claims to need non-null fields when what it really models is "given this thing, or nothing, produce a path".

Two smells travel together here, and both point at the same fix:

1. **A ternary at the call site whose only job is the absent case.**
2. **Two or more parameters destructured off the same object.** If `f(thing.id, thing.name)` is the call, `f(thing)` is the signature — otherwise the signature churns the moment a third field is needed, and every call site changes with it. (This is the same principle as the ">2 parameters → pass an object" standard, applied one step earlier.)

```ts
// BAD — caller owns the guard, and unpacks the object to re-pack it
const migrationCheckPath = selectedOrganization
  ? getMigrationCheckPath(selectedOrganization.id, selectedOrganization.name)
  : '';

export function getMigrationCheckPath(organizationId: string, organizationName: string): string {
  ...
}

// GOOD — the function owns its own absent case; caller reads as one line
const migrationCheckPath = getMigrationCheckPath(selectedOrganization);

export function getMigrationCheckPath(organization: DeleteOrganizationOption | null): string {
  if (!organization) {
    return '';
  }
  ...
}
```

Flag the **call site** (that is where the reader trips), and name the signature you want. When several call sites share the same guard, say so — the duplication is the argument.

> "i think that a better interface is to hide the condition inside the method and pass `selectedOrganization` to `getMigrationCheckPath`. if it is undefined/null return '' and if not, return the path."

---

## Quick Reference

| ID | Rule | Severity |
|----|------|----------|
| C-01 | No `I` prefix on interfaces (unless project convention) | WARNING |
| C-02 | Avoid `any` | WARNING |
| C-03 | Descriptive variable names | WARNING |
| C-04 | Remove comments (prod + test + mock; no WHY exception) | WARNING |
| C-05 | Extract magic strings to constants | CRITICAL |
| C-06 | No new .js files | CRITICAL |
| C-07 | Import ordering and absolute paths | INFO |
| C-08 | Linebreak formatting — before `if` and between sections | WARNING |
| C-09 | Extract test setup to beforeEach | CRITICAL |
| C-10 | Reuse test data with mock/actual prefix | CRITICAL |
| C-11 | Rename generic `result` | WARNING |
| C-12 | Remove unnecessary test timeouts | WARNING |
| C-13 | Avoid try-catch — let errors propagate | WARNING |
| C-14 | Don't explicitly `return undefined` | WARNING |
| C-15 | `it.each` — 2-3 params max, no `if` inside | WARNING |
| C-16 | File type suffixes (formatter/helper/utils/service) | INFO |
| C-17 | Schema/Model singular PascalCase, collection plural snake_case | WARNING |
| C-18 | Extract intermediate variables from complex chains | WARNING |
| C-19 | Simplify deeply nested conditional blocks | WARNING |
| C-20 | Reuse shared mock providers — don't redefine domain fixtures locally | WARNING |
| C-21 | Question every mock — don't mock what you can leave real | WARNING |
| C-22 | Question every type assertion (`as` / `!`) — one per occurrence | WARNING |
| C-23 | No redundant optional (`?` + `Maybe`/`\| undefined`) | INFO |
| C-24 | Question changes to fixture DATA, not just its type | WARNING |
| C-25 | Tooling bump (TS/eslint) needs a build/CI guard | WARNING |
| C-26 | Push the caller's guard into the callee; pass the object, not its fields | WARNING |
