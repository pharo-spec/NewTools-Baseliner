# Baseliner: plan

A tool to read, edit, validate and save Metacello baselines (`BaselineOf` classes) in Pharo.
It covers four needs: an editing API (transformations), a UI editor, a dependency validator with findings in the
style of MVS, and fixes that update a baseline from what the validator finds. It also releases a project with its
dependencies: tagging them and pinning them again in their parents' baselines (section 13).

Repository: `pharo-spec/NewTools-Baseliner`, code in `src`.

## 1. Input

- An installed `BaselineOf` class, or a Tonel `.class.st` file on disk.
- Both are always read through `MetacelloMVSBaselineSandbox`: from the Monticello definitions of the baseline it
  compiles an anonymous subclass of `BaselineOf`, installed nowhere, and builds the version spec with
  `MetacelloBaselineConstructor`. A baseline read from a file is never installed in the image.
- Later: source text pasted in the tool, and a repository plus version read as MVS reads it.

## 2. Editing: transformation objects

- Each edit is an object (`BslAddPackage`, `BslRenamePackage`, ...) that:
  1. checks its preconditions on the model (the version spec);
  2. rewrites the AST of the baseline source;
  3. shows a preview of the change before it is applied.
- After each edit the new source is read again through the sandbox, the model is rebuilt and the baseline is
  validated again.
- The baseline is never regenerated from the model: the model is resolved for one platform and does not hold the
  other `for:` blocks, the comments, the helper methods or custom code.

### Placement policy

- A transformation that changes or removes an existing element (rename a package, add a requirement to it,
  remove a group) edits every place where that element is declared: in `baseline:` and in the helper methods it
  calls with `spec`. The preview lists each place.
- A transformation that adds an element takes a target attribute, `#common` by default. It goes into the existing
  `spec for: #common do: [ ... ]` block, or into the method body when there is no `for:` block. When the attribute
  has no block yet, the transformation creates one.
- Adding inside a helper method is possible when the user names the method explicitly, never by default.

Done (step 4):

- The AST is not rewritten and reformatted: `BslSourceEditor` computes text edits at the positions of the parse
  tree (replace a literal, add or remove a name in a list, remove a statement or a cascade message with its period
  or semicolon, append a statement to a block), so the rest of each method keeps its layout and comments.
- `BslTransformation>>changesIn:` answers the `BslMethodChange`s (old and new source) without applying them: the
  preview. `BslBaselineDocument>>apply:` applies them and keeps the previous definitions; `undo` restores them. The
  document forgets its sandbox class and declarations, so they are read again from the new source.
- Transformations: `BslAddPackage`, `BslRemovePackage`, `BslRenamePackage`, `BslAddRequirement`,
  `BslRemoveRequirement`, `BslAddGroup`, `BslRemoveGroup`, `BslAddGroupMember`, `BslRemoveGroupMember`,
  `BslAddProject`, `BslRemoveProject`, `BslSetProjectRepository`, `BslSetProjectLoads`, `BslRemoveObsoleteApi`.
  They refuse (`BslTransformationRefused`) an undeclared element, a name already taken, a computed list.
- A requirement left empty is removed, and the `with: [ ]` block of a package with it when nothing else is in it;
  a group left empty keeps `#(  )`.
- Fixes attached by the checks: undeclared name (add the package, or drop the name), empty group (remove it),
  obsolete message (remove it), missing or indirect requirement (add it), unused requirement (remove it), package
  missing from the repository (remove it), undeclared package (add it). No fix yet for an unpinned project (needs a
  tag) nor for adding a project for an undeclared name (needs a repository).
- UI: Undo button, a context menu of fixes on the findings, a context menu of actions on the tree (asking for names
  with request dialogs), each previewed in `StBaselinerChangesPresenter` (diff) with Apply and Cancel.
- Validation now requires Transformations; the list of obsolete Metacello selectors moved to
  `BslDeclaration class>>obsoleteSelectors` (Core), so that Transformations does not need Validation.

## 3. Profiles

- One profile per platform attribute the baseline mentions in its `for:do:` blocks (the current Pharo, each
  `#pharoNN.x`, and the non-Pharo attributes).
- The constructor runs once per profile, through `MetacelloBaselineConstructor class>>on:project:`, with a
  `MetacelloProject` subclass that fixes its attributes.
- Every finding records the profile it comes from.

## 4. Validation

### Level 1: structural (inside the baseline)

- a `requires:` or group member naming something undeclared (error);
- requirement cycles (error);
- a name declared both as a package and as a project (error);
- `copyFrom:` naming an unknown project (error);
- doit selectors (`preLoadDoIt:`, `postLoadDoIt:`) that the baseline class does not implement (error);
- an empty group, or a group nobody uses (warning);
- a project without a repository, or with a version that is not pinned (branch, no tag) (warning);
- removed or deprecated Metacello API, using the sandbox's `usesRemovedMetacelloAPI` (warning);
- unsupported constructs (see section 7) (warning).

### Level 2: against the code

Run when the packages of the baseline are loaded in the image. `StDependencyChecker`
(`NewTools-DependencyAnalyser`) compares the real package dependencies with the declared `requires:`:

- a missing direct requirement (error);
- a requirement satisfied only transitively (warning: it breaks when the intermediate package drops it);
- a declared requirement that is never used (info);
- a declared package that does not exist in the image or the clone (error);
- a package of the repository that no baseline declares (warning).

Done (step 3), after the spike:

- `StDependencyChecker` itself looks packages up in the image, but its graph (`StPackageRelationGraph onPackages:`)
  works on packages of a private environment when its `StPackage`s are built from the packages. Message sends are
  not analysed (that analysis reads the image). `BslCodeDependencies` wraps it.
- Level 2 runs when the validator is given a package organizer (`BslValidator>>packageOrganizer:`), and only under
  the profile of the image: the loaded code is the one of this platform.
- A declared package missing from the repository is an error; one that is only not loaded (the tests, when only the
  default group is loaded) is an info, and when no package of the baseline is loaded one info says so.
- Undeclared packages are only looked for in a repository with a single baseline.
- Dependencies on packages of other projects are not checked yet: it needs to know which project provides a package
  (level 3).
- Bug found in `StPackageRelationGraph` (an extension package gets the inheritance dependencies of the extended class):
  in `~/.claude/P15-NewToolsBacklog.md`, filtered out by `BslCodeDependencies`.

### Level 3: against dependent projects

Optional and off by default. It fetches the baseline of each referenced project through the MVS version
sources, and checks that the names in `loads:` exist there and that the version exists.

## 5. Findings

- `BslFinding` follows the protocol of `MetacelloResolutionFinding` (`severity`, `kind`, `text`, `isError`,
  `isWarning`, `isInfo`), so the same reports and printing can show both. It adds:
  - `subject`: the name of the package, group or project concerned;
  - `profile`: the platform attributes it was found under;
  - `location`: the method and the source interval, so the editor can highlight it;
  - `fixes`: transformations that would solve it (a missing requirement offers `BslAddRequirement`, obsolete API
    offers its removal, an undeclared name offers adding a package or a project).
- A validation report holds the findings, with `errors`, `warnings` and `infos`, as `MetacelloResolution` does.
- Later: one Renraku rule could wrap the validator so that the browser flags broken baselines.

## 6. Transformations of the first version

| Area | Transformations |
|---|---|
| Packages | add, remove (and its uses in requirements and groups), rename (updating every `requires:` and group naming it), add or remove a requirement |
| Groups | add or remove a group, add or remove a member |
| Projects | add a project dependency (`baseline:with:` with repository and `loads:`), remove one, set its repository or version, set its `loads:` |
| Cleanup | remove calls to removed or obsolete Metacello API (`author:`, `blessing:`, `timestamp:`, `versionString:`, `file:`, ...) |

Later: rename a group, turn `project:with: [ spec className: 'BaselineOfX' ... ]` into `baseline: 'X' with:`, move a
declaration into or out of a `for:` block, sort the declarations, remove unused groups.

## 7. Unsupported constructs

- `includes:` on packages is not supported (it should be dropped from Metacello).
- Other unsupported constructs: arguments that are not literals (`spec package: self coreName`), code that is not a
  declaration (`ifTrue:`, loops, `Smalltalk at:`, the sandbox's `imageQueries`), obsolete constructs
  (`configuration:with:`, `import:`, ...).
- Reading and validating still work, because the constructor runs everything.
- Each unsupported construct gives a finding of kind `#unsupportedConstruct` (warning) with its location.
  `includes:` on a package suggests a `requires:` in the other direction.
- Transformations refuse to touch a declaration they cannot parse safely: their precondition fails and says why.
  Transformations elsewhere in the baseline remain possible.
- No automatic rewrite of `includes:` in the first version.

## 8. Document and saving

- Transformations work on an in-memory `BslBaselineDocument`: the class definition and the method sources.
- Each applied transformation is kept in the document history and can be undone until the document is saved.
- Saving is an explicit step, back to where the baseline came from:
  - an installed class: the changed methods are compiled into the class (a normal code change, recorded by
    Epicea, committed with Iceberg);
  - a Tonel file: the `.class.st` file is rewritten with the Tonel writer, changing only the changed methods.
- Before saving, the tool shows a diff of every changed method.
- Saving is refused while the document has errors in any profile, unless the user forces it.
- Later: "save as" to write a copy elsewhere.

Done (step 5):

- The document keeps the definitions it read or last saved: `unsavedChanges` answers one `BslMethodChange` per method
  whose source differs (`BslMethodChange` moved to Core). `save` writes them through its origin and empties the
  history, and does nothing when there is no change.
- `BslClassOrigin` compiles the new sources into the class, in the protocols of the methods they replace (logged
  only when the class is the installed one). `BslTonelFileOrigin` replaces the text of each changed method in the
  file, computed as the Tonel writer writes it in the line endings of the file, and keeps the rest of the file
  byte for byte. Rewriting the whole class with the Tonel writer was not chosen: it would change files written by
  another writer version or by hand.
- Both check, before writing anything, that each method is still what the document read, and otherwise signal
  `BslCannotSave` (as a document given as text does). Nothing is merged.
- The refusal of a baseline with errors is in the UI, since Core does not validate: the save preview warns about
  the errors of the last validation and its button reads "Save anyway".
- UI: a Save button, enabled when there are unsaved changes and an origin to save to; it shows the diff of every
  changed method (`StBaselinerChangesPresenter>>description:changes:`) with Save and Cancel.

## 9. UI

`StBaselinerPresenter`, a Spec application built last:

```
┌ Baseline: BaselineOfFoo  [Profile: pharo15 ▾]  Open… Validate Save Undo ┐
│ ▸ Projects        │ Package Metacello-MVS                               │
│   Clap            │  requires: Metacello-Core, IcebergLibraries  [+][-] │
│ ▸ Packages        │  declared in: baseline: (for: #common)              │
│   Metacello-Core  │  rename… remove                                     │
│   Metacello-MVS   ├─────────────────────────────────────────────────────┤
│ ▸ Groups          │ Source (selected element highlighted)               │
│   Core  default   │                                                     │
├───────────────────┴─────────────────────────────────────────────────────┤
│ ⛔ undeclaredName  Metacello-MVS-Tests  pharo13.x   [Fix: add project ▾] │
│ ⚠ missingRequire  Metacello-MVS → Clap  pharo15    [Fix: add requires ] │
└─────────────────────────────────────────────────────────────────────────┘
```

- left: tree of projects, packages and groups for the selected profile;
- centre: details of the selected element; its actions open the matching transformation with its preview;
- below: the source, with the selected element highlighted;
- bottom: the findings; double-click shows the location, "Fix" applies the attached transformations;
- later: a Roassal dependency graph tab, and opening the tool from a `BaselineOf` class in the system browser.

Done (built before the transformations, read-only for now):

- `StBaselinerPresenter` (package `NewTools-Baseliner-UI`): toolbar (Open... a Tonel file, Validate), profile drop
  list, "Check the code" check box (level 2), tree of projects, packages and groups of the selected profile, details
  and source of the selected element (its declaration selected), and the findings of all the profiles, errors first,
  under a summary line ("1 error, 1 warning, 0 infos (level 1)"). Selecting a finding selects its code.
- Opened with `StBaselinerPresenter openOnClass: BaselineOfFoo` or `openOn: aDocument`; examples
  `exampleWithProblems` and `exampleBaseliner`.
- Step 4 added the element actions and the fixes of the findings (context menus), the preview and Undo (see
  section 2). Step 5 added Save, with the diff of every changed method (see section 8).
- "Open..." chooses a `BaselineOf` class of the image in a `StBrowserSearchPresenter`; "From file..." reads a Tonel
  file (rare). Once pharo-spec/NewTools#1597 is merged, "Open..." sends `rememberSearchAs: #baseline` so the dialog
  starts with the last search.
- A "Release..." button opens the release window (`StBaselinerReleasePresenter`) on the baseline shown (see
  section 13).
- "Unused on disk" (beside "Dependents") is unchecked by default. `BslUnusedPackageOnDiskCheck` is an optional check
  (`BslCheck class>>isOptional`): `BslCheck class>>defaultChecks`, which validators run when no checks are given,
  leaves it out, so the release never runs it. Checking the box adds it.
- Menus to browse code: a package of the tree has "Browse package X" when it is loaded. An unused requirement
  ('Bloc' requires 'Bloc-Display') has "Browse package 'Bloc'", "Analyse the dependencies of 'Bloc'", "Browse
  baseline of 'Bloc'" and "Browse dependants of 'Bloc-Display'" (the tool of "Browse dependants" in Calypso,
  `StPackageDependenciesPresenter onDependantsOfPackagesNamed:`).
- Cleaning (`BslDeclareWithProject`) turns `baseline: 'X' with: [ ... ]` into `project: 'X' with: [ ... ]` without
  adding `className: 'BaselineOfX'`: Metacello resolves `BaselineOfX` for a `project:with:` as for a `baseline:with:`.
- An unused requirement or a requirement cycle can be ignored ("Ignore alert", `StBaselinerPresenter class>>ignorableKinds`). An ignored cycle no longer blocks the release. `BslWrongFindings` keeps the marks per baseline
  class, on its class side, in the image (across openings, saved with the image, never in the repository).
  `BslValidator>>validate` leaves the marked findings out, so neither the list nor the release counts them. A finding
  is identified by its kind, subject and text (`BslFinding>>wrongKey`). The "Flush marks (n)" button, right of
  "All", enabled when there are marks, forgets the marks "wrong" and "not relevant" of the baseline and validates
  again.
- Level 2: an extension method overriding a method of a superclass of the class it extends needs the package
  defining that method (`BslCodeDependencies>>addOverridesOf:to:`): `BlSvgPath>>hasCaps` in Bloc-Alexandrie-SVG
  overrides `BlElementGeometry>>hasCaps` of Bloc, so its requirement on Bloc is used.

## 10. Packages and names

- Packages, each with its `-Tests` package:
  - `NewTools-Baseliner-Core`: document, reading from a class or a Tonel file through the sandbox, profiles, saving;
  - `NewTools-Baseliner-Validation`: findings, report, checks of levels 1 and 2;
  - `NewTools-Baseliner-Transformations`: transformation objects and AST rewriting;
  - `NewTools-Baseliner-Release`: the release of a project with its dependencies (section 13), no UI;
  - `NewTools-Baseliner-UI`: the Spec application.
- `BaselineOfNewToolsBaseliner`, with groups `Core` (Core, Validation, Transformations, Release), `UI`, `Tests`, and
  `default` (all).
- Class prefix `Bsl` outside the UI (`BslBaselineDocument`, `BslProfile`, `BslFinding`, `BslValidationReport`,
  `BslValidator`, one class per check such as `BslUndeclaredNameCheck`, `BslTransformation` and its subclasses
  such as `BslAddPackage`, `BslRenamePackage`, and `BslReleaseTree`, `BslReleasePlan`, `BslReleaseRunner`). The UI
  classes are `StBaselinerPresenter`, `StBaselinerReleasePresenter` and `StBaselinerReleasePlanPresenter`.

## 11. Order of work

1. Core: the document, reading through the sandbox (class and Tonel file), profiles.
2. Validation, level 1.
3. Validation, level 2 (starting with a spike: can `StDependencyChecker` work on a private environment?).
4. Transformations, with preview and undo, and fixes attached to findings.
5. Saving (class and Tonel file).
6. UI.
7. Release, in six steps of its own (section 13).

## 12. Tests

- Fixture baselines are given as source text and turned into Monticello definitions, read through the sandbox as
  input (b) is: nothing is installed. Fixture classes for input (a) are built with the class builder in a private
  environment, never installed (no Epicea or changes-file trace).
- One test per check: a minimal baseline that triggers exactly that finding (kind, severity, subject, profile),
  and a close clean variant that gives none.
- One test per transformation: the expected source after it, the model validated again, undo giving back the
  original source, and the refused precondition in its own test (`...RaisesError` or "is refused").
- Level 2 checks run on small fixture packages, in a private environment if `StDependencyChecker` allows it,
  otherwise loaded and removed by test resources.
- Corpus: a helper method (such as `BslValidator class>>validateAllBaselinesInImage`, answering one report per
  baseline) runs the validator on all the `BaselineOf` classes of the image. It is not a test and is not run
  systematically for now.

## 13. Release

Agreed on 2026-11-27. Release a project with its dependencies: a dependency whose repository has commits after its
most recent tag gets a new tag, and its parent's baseline is pinned to that tag, bottom-up. In the MVS world every
dependency is pinned to a tag (never a branch), so a release is about a commit compared to the most recent tag.

### Phase 1: well-behaved projects only

1. **Scope**: the whole dependency tree, shown in a tree table with a check box per project; the user selects the
   projects to release.
2. **Release candidate**: the branch checked out in the project's Iceberg clone, after a fetch.
   - uncommitted changes in the image, or commits not pushed: **not ready** (not selectable). A tag must point at a
     commit everyone can load;
   - clone behind its remote: **behind**.
3. **Needs release**: commits after the highest `vX.Y.Z` tag.
4. **Tags**: one choice per selected row: three proposals computed from the latest tag (patch, the default; minor;
   major), or free text. A tag that already exists, is not `vX.Y.Z`, or is not after the latest version tag is
   refused. The commits since the last tag (subject lines) are shown to help choose (is it a major?).
5. **Execution** (the tool does everything): a plan is shown first (every commit, tag and push, per project, in
   order), then run after one confirmation, bottom-up: edit the parent's baseline (`BslSetProjectRepository`), save,
   commit, push, create the tag, push the tag. It stops at the first failure and reports where (what was pushed stays
   pushed). The root project is tagged and pushed only when it is selected; otherwise its baseline is updated and
   committed. One commit per parent listing its new pins: "Pin Clap to v1.0.1, Commander to v2.0.1".
6. **Where a baseline is edited**: in the Tonel file of the clone, committed alone. When the image works on that
   branch, its working copy moves to the new commit and a baseline loaded in the image is loaded again from it, so
   that the image and the repository agree.
7. **Push rights**: asked to GitHub with the user's Iceberg credentials (`IceGitHubAPI>>canPushTo:project:`, an
   extension). Denied: **read only** (shown with its state, not selectable). Unknown (GitLab, local, no credentials,
   no answer): needs release with the warning "(push rights unknown)", selectable; the push itself will tell. A
   parent of a project that cannot be released can still be released, pinned to the old tag; the plan says so.
8. **Missing clones**: cloned through Metacello's integration of Iceberg while building the tree; a failure to clone
   or fetch is a state (not ready), not an error.
9. **Errors block**: a project whose baseline has Baseliner errors (level 1) is **has errors**, not selectable; its
   parents stay pinned to its current tag. Warnings and infos do not block.
10. **Well-behaved** (phase 1 only supports these):
    1. on GitHub, declared as `spec baseline: 'X' with: [ spec repository: 'github://owner/repo:TAG/subdir' ]`, with
       a literal repository, the same in every declaration and every parent;
    2. pinned to a `vX.Y.Z` tag (not a branch, not a range);
    3. its repository has `vX.Y.Z` tags, and no tag that looks like a version without being a strict `vX.Y.Z`
       reads above the latest one (read leniently: `v0.10` as 0.10.0, `v2.0.0-alpha` as 2.0.0). Old loose tags below
       the latest, such as `v0.10` next to `v3.1.0` in Bloc, are ignored;
    4. its baseline reads without Baseliner errors (level 1).
    Any other project is **not supported yet: <reason>**, not selectable; its parents keep their pin.
11. **Children of a node**: a project being released contributes its baseline at the checked-out commit (what will
    be released); a project not released contributes its baseline at its pinned tag (what its parent loads).
    Selecting a project therefore reads the tree again, from the repositories as last fetched.
12. **Node states**: up to date, needs release, not ready, behind, read only, has errors, not supported yet.
13. **Reasons**: every state other than up to date and needs release comes with a reason written for the user: what
    is wrong, why a release needs it, and what to change, naming the baseline to edit. E.g. "BaselineOfAIGraphAlgorithms
    does not pin it to a version: its repository, github://pharo-ai/external-dependencies, names no tag, so Metacello
    loads its default branch. A release compares its commits with the pinned vX.Y.Z tag, then pins the new tag
    instead. In BaselineOfAIGraphAlgorithms, pin it to an existing tag: github://pharo-ai/external-dependencies:vX.Y.Z."

The class comment of `BslReleaseTree` lists the 21 checks and their order; `BslReleaseTreeTest` gives the reason
of each one.

### Code

- Package `NewTools-Baseliner-Release` (and `-Tests`), no UI; requires Core and Validation (and so Transformations):
  - `BslReleaseTree`: the root and its dependencies, one `BslReleaseNode` per project, with its state and reason,
    and the user's choices (`selectForRelease:`, `tag:as:`, `proposedTagsOf:`, `refusalOf:for:`);
  - `BslReleasePlan`: the ordered steps built from the selected nodes and their tags, a value shown before running,
    with notes on what it keeps;
  - `BslReleaseStep` and its subclasses, in the order a released project goes through them: `BslPinStep`,
    `BslCommitStep`, `BslPushStep`, `BslTagStep`, `BslPushTagStep`;
  - `BslReleaseRunner`: runs a plan, stops at the first failure, reports what was done, what failed and why, and
    what was not done;
  - `BslRepositoryAccess`: the only class touching git or GitHub (fetch, version tags, commits since a tag, dirty /
    unpushed / behind, push rights, clone, baseline at a tag or at the checked-out commit, commit, push, create and
    push a tag); `BslIcebergRepositoryAccess` implements it with Iceberg and `IceGitHubAPI`;
  - `BslRepositoryDescription`: a repository string `github://owner/project:vX.Y.Z/src` read into its parts.
- Extensions: `IceTag>>isVersionTag` and `semanticVersion`, `IceSemanticVersion class>>fromString:` and
  `isVersionNumberString:`, `IceGitHubAPI>>canPushTo:project:`.

### UI

- A separate window, `StBaselinerReleasePresenter`, opened from the "Release..." button of the Baseliner toolbar on
  the baseline shown, or directly (`openOnClass: BaselineOfFoo`); examples `exampleRecorded` (no network) and
  `exampleNewToolsBaseliner`. It is also a standalone tool: its "Open..." button asks for a `BaselineOf` class of
  the image, with the dialog of the Baseliner (`StBaselinerPresenter class>>chooseBaselineClassFrom:`), and shows
  its release, read through the same repository access.
- The menu of a project has "Commit...": the commit window of Iceberg on its clone, enabled when it has changes in the image not committed; closing it refreshes the release window.
- Tree table (project, state, latest tag, commits count, details), check boxes on selectable rows only; below, the
  selected project, its repository, who depends on it, the commits since its latest tag, and its tag (typed or
  chosen among the proposals, a refusal shown under it). Refresh fetches and reads the tree again.
- "Plan..." shows the plan (`StBaselinerReleasePlanPresenter`); "Release..." shows it again to be accepted, runs it,
  shows the report of the runner, and reads the repositories again.

### Tests (no network, never the user's repositories)

- `BslRecordedRepositoryAccess`: in-memory access given tags, commits, rights, dirty/unpushed/behind flags, recording
  the commits, pushes and tags asked (as MVS does with `MetacelloMVSRecordedSource`). Tree states, plan and runner
  (order, stop at the first failure) are tested with it (`BslReleaseTestCase` and its subclasses).
- `BslIcebergRepositoryAccessTest`: the Iceberg implementation on local repositories created in a temporary
  directory, each with a bare repository as its remote. Push rights through `IceGitHubAPI` are not tested
  automatically (checked by hand).

### Order of work (each step tested and committed before the next)

1. Repository access, read side: `BslRepositoryAccess` and the recorded access. Done (`3fd1b78`).
2. Release tree from a root baseline: node states, children as in item 11. Done (`928ab0d`).
3. Release window, read-only, and the "Release..." button in the Baseliner. Done (`c17fe59`).
4. Selection and tags: check boxes, tag proposals, refusal of existing or malformed tags. Done (`d2856a2`).
5. Plan: `BslReleasePlan` built from the choices, bottom-up, shown before running. Done (`d963975`).
6. Runner, write side: pin, commit, push, tag, push the tag; stop at the first failure. Done (`04752e0`).

### Phase 2: MVS integration (later)

- Before a release, run the MVS validator: the tree, the clones and the findings come from MVS validation and its
  resolve phase (`MetacelloMVSResolver`, versions through `MetacelloMVSRepositorySource` /
  `IceMetacelloRepositoryAdapter>>versions`, i.e. the tags of the Iceberg clone). Tag forms and version ordering then
  follow MVS (`MetacelloSemanticVersionNumber`, odd tags ignored as MVS ignores them). Choosing between two pins of
  the same project (refused in phase 1) is then a resolution done by MVS.
- Check whether the resolved baseline can be released and whether it has errors.
- Add the kinds of finding MVS reports as Baseliner checks (`BslCheck` subclasses). Kinds seen in the image:
  `#cannotResolve`, `#cycle`, `#majorConflict`, `#baselineFailure`, `#missingGroup`, `#missingBaseline`,
  `#repositoryFailure`, `#platformBlock`, `#imageQuery`, `#removedAPI`, `#copiedProject`, `#fileTreeFormat`, `#dev`,
  `#raisedWithSibling`, and the upgrade infos `#taggedVersionAvailable`, `#raisedByOthers`, `#newerInMajor`,
  `#newerMajor` (`MetacelloMVSUpgradeFinding`).
- Then plug the first-class checks (the `BslCheck` hierarchy) into MVS to replace the findings of its validator.
