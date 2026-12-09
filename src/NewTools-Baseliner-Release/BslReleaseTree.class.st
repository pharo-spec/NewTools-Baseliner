"
I am the dependency tree of a project to release. From the baseline of a root project, I read every project it depends on, transitively, and I decide, for each one, whether it can be released now and, if not, why. I answer one `BslReleaseNode` per project, carrying its state and the reason. I also hold the choices of the user: which projects to release, and with which tag.

I read and change nothing in the image: I only clone the dependencies missing on this machine and fetch every repository. Tagging, re-pinning and pushing are made by the `BslReleaseRunner` of my plan (`runner`).

## Examples

```
BslReleaseTree exampleRecorded
```

## Architecture

My collaborators, each with one job:

- `BslRepositoryAccess` answers every fact about a repository: whether it is cloned, its tags, its checked-out branch, its commits since a tag, whether it is dirty, unpushed or behind, the push rights of the user, and the baseline of a project as loaded in the image. `BslIcebergRepositoryAccess` reads them from Iceberg, git and GitHub; `BslRecordedRepositoryAccess` answers recorded facts, so that I can be built without network.
- `BslBaselineDocument` is a baseline read as source. Its `currentVersion` tells the projects it depends on (for the profile of this image); its `declarations` tell how each one is written, which I need to know whether it can be pinned again.
- `BslRepositoryDescription` reads a repository string, `github://owner/project:vX.Y.Z/src`, into its parts.
- `BslValidator`, without package organizer, finds the errors of a baseline at level 1.
- `BslReleaseNode` holds the result for one project.

`build` walks the projects breadth first, with a queue of (node, baseline telling its dependencies):

1. `evaluateRoot` checks the root and answers the document I was given.
2. For each queued node, `addDependenciesOf:from:to:` reads the projects its baseline depends on. For each one:
   - `declare:in:` reads how the parent declares it (the declaration checks below);
   - a project met for the first time becomes a node, `evaluate:` checks it and answers the baseline telling its own dependencies, and the node is queued with it;
   - a project met again keeps its node, and `check:declaredBy:as:` checks that this parent pins it like the first one.

Which baseline tells the dependencies of a project:
- the root: the document I was given, what will be released;
- any other project: its `BaselineOf` class loaded in the image (`BslRepositoryAccess>>baselineDocumentNamed:of:`); a release works on the baselines of the image only.

## The checks

They run in this order; the first that fails decides the state of the project and its reason. A project that fails a check marked (stop) has no children: its baseline is not read.

A reason is written for the user, who reads it in the release window: it says what is wrong, why a release needs it, and what to change, naming the baseline to edit (`BaselineOfRoot pins it to master, which is not a tag of ... In BaselineOfRoot, pin it to an existing vX.Y.Z tag.`). The tests of `BslReleaseTreeTest` give the reason of each check.

Declaration, in the baseline of the parent, by `literalRepositoryOf:in:` and `declare:in:`; each fails as ""not supported yet"" (stop, except 8):
1. declared with `spec project: 'X' with: [ spec className: 'BaselineOfX'; ... ]`, the main form, or with `spec baseline: 'X' with: [ ... ]`, accepted with a warning that does not prevent the release (`BslReleaseNode>>warnings`, shown after its state);
2. its block sends `repository:`;
3. the repository is a literal string, so that a release can replace it;
4. every declaration of the project names the same repository;
5. the repository reads as `type://owner/project[:version][/path]`;
6. it is on GitHub;
7. it names a version, otherwise Metacello loads the default branch;
8. every parent pins the same version, checked by `check:declaredBy:as:` when the project is met again, so after its other checks: it keeps the children already read.

Repository, by `cloneAndFetch:` and `fetch:`; each fails as ""not ready"" (stop), with the message of the error:
9. a clone is on this machine, cloned when missing;
10. it can be fetched.

Tags, by `checkTagsOf:`; each fails as ""not supported yet"" (stop):
11. the pinned version is a tag, not a branch;
12. that tag is a strict `vX.Y.Z`;
13. no tag that looks like a version without being a strict `vX.Y.Z` (`1.1`, `v2`, `V1.0-rc1`) reads above the current `vX.Y.Z` version, nor exists without one, since releases are numbered from the current one: `versionReadIn:` reads such a tag leniently (`v0.10` as 0.10.0). Old tags below the current version, such as `v0.10` next to `v3.1.0`, are ignored.

Baseline, by `evaluate:`:
14. the image has `BaselineOf<Name>` loaded: otherwise ""not supported yet"" (stop).

Release state, by `evaluate:releasing:` and `isReady:`, on the baseline that would be released:
15. no error at level 1: otherwise ""has errors"", with the first error;
16. a branch is checked out, or the clone is detached exactly at the version its parents pin (then it is ""up to date""): otherwise ""not ready"";
17. the image has no uncommitted change for it: otherwise ""not ready"";
18. it has no unpushed commit: otherwise ""not ready"";
19. it is not behind its remote: otherwise ""behind"";
20. it has commits after its current `vX.Y.Z` version, or no such version: otherwise ""up to date"";
21. the user may push to it: denied gives ""read only""; unknown gives ""needs release"" with the warning ""(push rights unknown)""; granted gives ""needs release"".

The root goes through checks 6, 9 (it must already be cloned: ""not ready"" when no Iceberg repository holds its baseline, or when the URL given has no clone), 10, 13 and 15 to 21: it has no parent to declare or pin it.

## Design Rationale

- A project is identified by its baseline class (the `className` Metacello resolves for each declaration), not by the name a parent declares it with: that name is an alias, local to the baseline declaring it (`spec project: 'ClapCore' with: [ spec className: 'BaselineOfClap' ... ]`). So a node is named after its class without prefix (`Clap`), and the declarations of the same class, in one parent or several, are one node: the project loaded, committed and tagged. Each node keeps, per parent, the aliases it is declared with (`BslReleaseNode>>aliasesIn:`), copies excepted since they follow their source: the declaration checks read them, and pinning a new version edits each of them in that parent (`BslReleasePlan>>pin:in:of:pushing:`).

- Only well-behaved projects can be released in phase 1 of the release plan: the checks 1 to 14 say why a project is not, and its parents then keep their pin on it.
- Check 3 is mine because `BslSetProjectRepository`, which will re-pin the parents, replaces a computed repository by a literal, losing what it computed.
- Check 8: choosing between two pins is a resolution, left to MVS in phase 2. Walking breadth first makes the first pin the one of the parent nearest to the root.
- The order of checks 15 to 21 is a choice: a broken baseline is reported before the state of its repository, and a repository that cannot be tagged now before whether it needs to be.
- Unknown push rights do not prevent a release: outside GitHub, or without credentials, the push itself will tell.
- A failure to clone or fetch is a state, not an error: the repositories are not ours.
- Selecting a project changes its children (item 11 of the release plan), so the tree is read again, from the repositories as last fetched: selecting does not go to the network, except for push rights. The choices are kept by project name across readings; a project no longer needing a release loses its choice, and the tree is read again until the choices are stable.
- A tag is refused when it is not a strict `vX.Y.Z` (the only tags a release reads), already exists, or is not after the current version, since Metacello takes the highest (`refusalOf:for:`). The proposals are the next patch (the default), minor and major versions; `v1.0.0`, `v0.1.0` and `v0.0.1` for a first release.

## Usage

`StBaselinerReleasePresenter` shows me. I am created with `on:access:`, which asks the access for the clone holding the root, or `on:projectUrl:access:`; then `build` reads everything. Sent again, `build` fetches and reads the repositories again into new nodes (the Refresh button of the release window). `plan` answers the `BslReleasePlan` of the choices, and `runner` a `BslReleaseRunner` of that plan. The user's choices go through `selectForRelease:`, `deselectForRelease:` and `tag:as:` (with `proposedTagsOf:` and `refusalOf:for:`), each node being one of the current reading: after a selection, ask `nodeNamed:` for the new ones. `root`, `nodes` and `nodeNamed:` answer the result. Building talks to git and GitHub through the access, and may take a while.
"
Class {
	#name : 'BslReleaseTree',
	#superclass : 'Object',
	#instVars : [
		'document',
		'projectUrl',
		'access',
		'root',
		'nodes',
		'choices',
		'fetching'
	],
	#category : 'NewTools-Baseliner-Release',
	#package : 'NewTools-Baseliner-Release'
}

{ #category : 'private - demo' }
BslReleaseTree class >> demoBaselineOf: aProjectName declaring: aString [

	^ BslBaselineDocument
		  tonelNamed: 'BaselineOf' , aProjectName
		  withMethods: { (BslBaselineDocument baselineMethodDeclaring: ('spec package: ''{1}-Core''. {2}' format: {
			    aProjectName.
			    aString })) }
]

{ #category : 'private - demo' }
BslReleaseTree class >> demoPin: aProjectName at: aTagName [

	^ 'spec project: ''{1}'' with: [ spec className: ''BaselineOf{1}''; repository: ''{2}:{3}/src'' ].' format: {
		  aProjectName.
		  (self demoUrlOf: aProjectName).
		  aTagName }
]

{ #category : 'private - demo' }
BslReleaseTree class >> demoRecord: aProjectName in: anAccess commits: subjectLines declaring: aString [
	"Record aProjectName in anAccess: its history, v1.0.0 on its first commit, and the same baseline at the tag and at its head"

	| url baseline |
	url := self demoUrlOf: aProjectName.
	baseline := self demoBaselineOf: aProjectName declaring: aString.
	anAccess
		repository: url commits: subjectLines;
		repository: url tag: 'v1.0.0' at: 1;
		repository: url baseline: baseline at: 'v1.0.0';
		repository: url baseline: baseline
]

{ #category : 'private - demo' }
BslReleaseTree class >> demoUrlOf: aProjectName [

	^ 'github://pharo-contributions/' , aProjectName
]

{ #category : 'examples' }
BslReleaseTree class >> exampleRecorded [
	"The nodes of a release tree read from a recorded access, each with its state"

	<example>
	^ (self instanceRecorded nodes collect: [ :each | each name -> each stateText ]) asOrderedDictionary inspect
]

{ #category : 'instances' }
BslReleaseTree class >> instanceRecorded [
	"Root depends on Clap, which needs a release and depends on Commander, up to date, and on a project on GitLab, not supported"

	<sampleInstance>
	| access rootDeclarations |
	access := BslRecordedRepositoryAccess new.
	self
		demoRecord: 'Commander'
		in: access
		commits: #( 'First' )
		declaring: ''.
	self
		demoRecord: 'Clap'
		in: access
		commits: #( 'First' 'Fix the parser' 'Add an option' )
		declaring: (self demoPin: 'Commander' at: 'v1.0.0')
			, 'spec project: ''Shapes'' with: [ spec className: ''BaselineOfShapes''; repository: ''gitlab://pharo-contributions/Shapes:v1.0.0'' ].'.
	rootDeclarations := self demoPin: 'Clap' at: 'v1.0.0'.
	self
		demoRecord: 'Root'
		in: access
		commits: #( 'First' )
		declaring: rootDeclarations.
	^ (self
		   on: (BslBaselineDocument onTonelString: (self demoBaselineOf: 'Root' declaring: rootDeclarations))
		   projectUrl: (self demoUrlOf: 'Root')
		   access: access)
		  build;
		  yourself
]

{ #category : 'instance creation' }
BslReleaseTree class >> on: aDocument access: aRepositoryAccess [
	"The tree of the project whose baseline is aDocument, released from the clone aRepositoryAccess finds holding it"

	^ self on: aDocument projectUrl: (aRepositoryAccess projectUrlOfBaseline: aDocument baselineClassName) access: aRepositoryAccess
]

{ #category : 'instance creation' }
BslReleaseTree class >> on: aDocument projectUrl: aProjectUrl access: aRepositoryAccess [
	"The tree of the project whose baseline is aDocument, in the repository aProjectUrl (github://owner/name), read through aRepositoryAccess. Nothing is read before build"

	^ self new
		  setDocument: aDocument projectUrl: aProjectUrl access: aRepositoryAccess;
		  yourself
]

{ #category : 'accessing' }
BslReleaseTree >> access [

	^ access
]

{ #category : 'private - building' }
BslReleaseTree >> addDependenciesOf: aNode from: aDocument to: aQueue [
	"Make the projects aDocument depends on the children of aNode, one per baseline class (dependencyGroupsIn:), the identity of a project in a release: its node is named after that class, whatever names (aliases) the parents use. Each declaration that is not a copy is recorded as an alias of the node in aNode, so that pinning it again edits it; a copy follows its source. A project met for the first time gets the declaration checks (1-7) on its first declaration, then evaluate: (9-21), and is queued with the baseline telling its own dependencies; its other declarations, and a project met again, get check 8. A project whose spec Metacello resolves to no class name names no baseline: it is not supported. A project:with: without className: is not such a project: Metacello resolves BaselineOf<name> for it, as for a baseline:with:. A child knows its parent before it is checked, so that its reasons can name the baseline pinning it"

	(self dependencyGroupsIn: aDocument) do: [ :group |
		| id child |
		id := group key ifNil: [ group value first ] ifNotNil: [ :className | self projectNameOfClass: className ].
		child := nodes at: id ifAbsent: [ nil ].
		group value do: [ :each |
			| declared |
			(child isNotNil and: [ self isCopy: each in: aDocument ]) ifFalse: [
				declared := BslReleaseNode named: id.
				declared declarationName: each.
				group key
					ifNil: [
						declared beNotSupported:
							('{1} declares it with spec project: ''{2}'' with: [ ... ] without className:, so Metacello does not load a baseline for it. In {1}, add spec className: ''BaselineOf...''.'
								 format: {
									 aDocument baselineClassName.
									 each }) ]
					ifNotNil: [ self declare: declared in: aDocument ].
				(self isCopy: each in: aDocument) ifFalse: [
					declared repository ifNotNil: [ :repository | declared addAlias: each in: aNode name repository: repository ] ].
				child
					ifNil: [
						child := declared.
						nodes at: child name put: child.
						aNode addChild: child.
						aQueue add: child -> (self evaluate: child) ]
					ifNotNil: [
						declared aliases do: [ :alias | child addAlias: alias value key in: alias key repository: alias value value ].
						self check: child declaredBy: aNode as: declared.
						aNode addChild: child ] ] ] ]
]

{ #category : 'accessing' }
BslReleaseTree >> baselineClassOf: aNode [
	"The BaselineOf class of the project of aNode loaded in the image, to browse its code; nil when it is not loaded"

	^ self class environment classNamed: (self baselineNameOf: aNode)
]

{ #category : 'private - building' }
BslReleaseTree >> baselineDeclarationsOf: aNode in: aDocument [
	"Declaration check 1 of the class comment: aDocument declares aNode (by the name it uses, its declarationName, maybe an alias) with spec project: 'X' with: [ ... ], the main form, or spec baseline: 'X' with: [ ... ], accepted with a warning finding (not baseline: alone, nor a copy). Answer those declarations, or nil when aNode is not supported"

	| declarations alias |
	alias := aNode declarationName.
	declarations := aDocument declarations select: [ :each | each isProject and: [ each name = alias ] ].
	(declarations isNotEmpty and: [
		 declarations allSatisfy: [ :each |
			 (#( #project:with: #baseline:with: ) includes: each node selector) and: [ each node arguments last isBlock ] ] ]) ifFalse: [
			^ self
				  notSupported: aNode
				  because:
					  ('{1} declares it without spec project: ''{2}'' with: [ spec className: ''{3}''; repository: ''...'' ], the form a release edits to pin a new version. Declare it that way in {1}.'
						   format: {
							   aDocument baselineClassName.
							   alias.
							   aNode baselineClassName }) ].
	(declarations anySatisfy: [ :each | each node selector = #baseline:with: ]) ifTrue: [
		aNode addFinding: (BslFinding
			 warningKind: #baselineDeclaration
			 subject: aNode name
			 text:
				 ('{1} declares it with spec baseline: ''{2}'' with: [ ... ]; prefer spec project: ''{2}'' with: [ spec className: ''{3}''; repository: ''...'' ]'
					  format: {
						  aDocument baselineClassName.
						  alias.
						  aNode baselineClassName })) ].
	^ declarations
]

{ #category : 'accessing' }
BslReleaseTree >> baselineDocumentOf: aNode [
	"The baseline of the project of aNode, to read and change it: the document released for the root, the baseline at the head of its clone for a dependency; nil when its repository is not understood or holds no baseline"

	aNode == root ifTrue: [ ^ document ].
	^ aNode projectUrl ifNotNil: [ :url |
		  [ access baselineDocumentNamed: aNode name of: url ]
			  on: NotFound
			  do: [ nil ] ]
]

{ #category : 'private - evaluating' }
BslReleaseTree >> baselineNameOf: aNode [
	"The name of the BaselineOf class of aNode, its identity, which names it in the reasons"

	^ aNode baselineClassName
]

{ #category : 'building' }
BslReleaseTree >> build [
	"Fetch every repository, check every project, and keep the choices of the projects still selectable. See buildTree, and the class comment for the architecture and the checks"

	fetching := true.
	self buildTree
]

{ #category : 'private - building' }
BslReleaseTree >> buildTree [
	"Walk the root and its dependencies breadth first, with a queue of (node -> the baseline telling its dependencies), so that a project shared by several parents is first met through the one nearest to the root. Then drop the choices of the projects no longer selectable: their children change, so walk again until the choices are stable"

	| queue |
	nodes := OrderedDictionary new.
	root := BslReleaseNode named: (document baselineClassName allButFirst: 'BaselineOf' size).
	root repository: (projectUrl ifNotNil: [ BslRepositoryDescription fromString: projectUrl ]).
	nodes at: root name put: root.
	queue := OrderedCollection with: root -> self evaluateRoot.
	[ queue isEmpty ] whileFalse: [
		| next |
		next := queue removeFirst.
		next value ifNotNil: [ :baseline | self addDependenciesOf: next key from: baseline to: queue ] ].
	self dropChoicesNoLongerSelectable ifTrue: [ self buildTree ]
]

{ #category : 'private - building' }
BslReleaseTree >> check: aNode declaredBy: aParent as: aDeclaredNode [
	"Check 8 of the class comment. aNode, met already, is declared again by aParent as aDeclaredNode (the declaration checks done): aNode takes the warnings of this declaration, and becomes not supported when it fails them, or pins another version than the first parent. Choosing between two pins is a resolution, left to MVS in phase 2"

	aDeclaredNode warnings do: [ :each | aNode addFinding: each ].
	aDeclaredNode isNotSupported ifTrue: [ ^ aNode beNotSupported: aDeclaredNode reason ].
	aNode pinnedTagName = aDeclaredNode pinnedTagName ifTrue: [ ^ self ].
	aNode beNotSupported:
		('{1} pins it to {2} and {3} to {4}: a release would not know which version to start from. Pin the same version in both baselines.'
			 format: {
				 (self baselineNameOf: aNode parents first).
				 aNode pinnedTagName.
				 (self baselineNameOf: aParent).
				 aDeclaredNode pinnedTagName })
]

{ #category : 'private - evaluating' }
BslReleaseTree >> checkLooseTagsOf: aNode in: someTags [
	"Tag check 13 of the class comment: none of someTags, the tags of the repository of aNode, looks like a version without being a strict vX.Y.Z and reads above the current vX.Y.Z version, or exists without one, since the next release is numbered from the current one. Older loose tags (v0.10 next to v3.1.0) are ignored. Answer whether it passes; otherwise aNode is not supported"

	| current loose |
	current := access currentVersionTagOf: aNode projectUrl.
	loose := someTags
		         detect: [ :each |
			         (self looksLikeVersion: each name) and: [
				         each isVersionTag not and: [ current isNil or: [ current semanticVersion < (self versionReadIn: each name) ] ] ] ]
		         ifNone: [ ^ true ].
	aNode beNotSupported: (current
		 ifNil: [
			 'its repository has the tag {1}, which looks like a version, but no vX.Y.Z version: a release numbers the new version from the current vX.Y.Z version, and would ignore {1}. Rename its versions as vX.Y.Z.'
				 format: { loose name } ]
		 ifNotNil: [
			 'its repository has the tag {1}, which reads as a version above its current vX.Y.Z version, {2}, but is not of the form vX.Y.Z: a release numbers the new version from {2}, and would ignore {1}. Rename {1} as vX.Y.Z, or delete it.'
				 format: {
					 loose name.
					 current name } ]).
	^ false
]

{ #category : 'private - evaluating' }
BslReleaseTree >> checkPinOf: aNode in: someTags [
	"Tag checks 11 and 12 of the class comment: the version the parents of aNode pin is one of someTags, the tags of its repository (11), and a strict vX.Y.Z (12). Answer whether they pass; otherwise aNode is not supported"

	| pinned parent tag |
	pinned := aNode pinnedTagName.
	pinned ifNil: [ ^ true ].
	parent := self baselineNameOf: aNode parents first.
	tag := someTags detect: [ :each | each name = pinned ] ifNone: [
		       aNode beNotSupported:
			       ('{1} pins it to {2}, which is not a version of {3} (a branch?), so Metacello loads whatever that branch holds. A release compares its commits with the pinned vX.Y.Z version, then pins the new version instead. In {1}, pin it to an existing vX.Y.Z version.'
				        format: {
					        parent.
					        pinned.
					        aNode projectUrl }).
		       ^ false ].
	tag isVersionTag ifTrue: [ ^ true ].
	aNode beNotSupported:
		('{1} pins it to {2}, which is not of the form vX.Y.Z: a release numbers its new version from the pinned one. Tag that commit vX.Y.Z, and pin that version in {1}.'
			 format: {
				 parent.
				 pinned }).
	^ false
]

{ #category : 'private - evaluating' }
BslReleaseTree >> checkTagsOf: aNode [
	"Tag checks 11 to 13 of the class comment, the pin first (checkPinOf:in:), then the tags looking like versions (checkLooseTagsOf:in:). Without pin (the root), only 13. Answer whether they pass; otherwise aNode is not supported"

	| tags |
	tags := access tagsOf: aNode projectUrl.
	^ (self checkPinOf: aNode in: tags) and: [ self checkLooseTagsOf: aNode in: tags ]
]

{ #category : 'private - evaluating' }
BslReleaseTree >> cloneAndFetch: aNode [
	"Repository checks 9 and 10 of the class comment: clone the repository of aNode when this machine has none, as Metacello would to load it, then fetch it, so that tags, commits and behind are those of the remote. Answer whether it went well; otherwise aNode is not ready"

	(access isCloned: aNode projectUrl) ifFalse: [
		[ access clone: aNode projectUrl ]
			on: Error
			do: [ :error |
				aNode beNotReady: 'cannot clone: ' , error messageText.
				^ false ] ].
	^ self fetch: aNode
]

{ #category : 'private - building' }
BslReleaseTree >> declare: aNode in: aDocument [
	"Declaration checks 5 to 7 of the class comment, after 1 to 4 (literalRepositoryOf:in:): the repository aDocument declares for aNode reads as type://owner/project, is on GitHub and names a version. Gives aNode that repository, or makes it not supported"

	| string description |
	string := self literalRepositoryOf: aNode in: aDocument.
	string ifNil: [ ^ self ].
	description := BslRepositoryDescription fromString: string.
	description ifNil: [
		^ aNode beNotSupported:
			  ('its repository, {1}, is not of the form type://owner/project:version/path: a release can neither read its version nor replace it. Write it in that form.'
				   format: { string }) ].
	aNode repository: description.
	description isGitHub ifFalse: [ ^ aNode beNotSupported: (self notOnGitHubReason: string) ].
	description version ifNil: [
		^ aNode beNotSupported:
			  ('{1} does not pin it to a version: its repository, {2}, names no version, so Metacello loads its default branch. A release compares its commits with the pinned vX.Y.Z version, then pins the new version instead. In {1}, pin it to an existing version: {3}.'
				   format: {
					   aDocument baselineClassName.
					   string.
					   (description withVersion: 'vX.Y.Z') asString }) ]
]

{ #category : 'private - building' }
BslReleaseTree >> dependencyGroupsIn: aDocument [
	"The projects aDocument depends on for the profile of this image, grouped by the BaselineOf class Metacello loads for them (the className of their specs, resolved for a copy): this class is the identity of a project in a release, their names only aliases local to aDocument. Answer associations from that class name (nil when Metacello resolves no class name for a project, which is then no baseline; a project:with: without className: resolves to BaselineOf<name>) to the names declaring it, a declaration that is not a copy first. None when Metacello cannot build that version"

	| groups |
	groups := OrderedCollection new.
	[
		(aDocument currentVersion projects ifNil: [ #(  ) ]) do: [ :each |
			| className |
			className := each className.
			(className isNil or: [ (groups anySatisfy: [ :group | group key = className ]) not ])
				ifTrue: [ groups add: className -> (OrderedCollection with: each name) ]
				ifFalse: [ (groups detect: [ :group | group key = className ]) value add: each name ] ] ]
		on: Error
		do: [ ^ #(  ) ].
	^ groups collect: [ :group |
		  group key -> ((group value reject: [ :each | self isCopy: each in: aDocument ])
		   , (group value select: [ :each | self isCopy: each in: aDocument ])) ]
]

{ #category : 'selecting' }
BslReleaseTree >> deselectForRelease: aNode [
	"Do not release aNode: its dependencies are again those of the tag its parents pin, the tree is read again without fetching"

	choices removeKey: aNode name ifAbsent: [ ^ self ].
	self readAgain
]

{ #category : 'accessing' }
BslReleaseTree >> document [

	^ document
]

{ #category : 'private - building' }
BslReleaseTree >> dropChoicesNoLongerSelectable [
	"Drop the choices of the projects missing from the tree or no longer needing a release. Answer whether some were dropped"

	| dropped |
	dropped := choices keys reject: [ :each |
		           (nodes at: each ifAbsent: [ nil ]) ifNil: [ false ] ifNotNil: [ :node | node isSelectable ] ].
	dropped do: [ :each | choices removeKey: each ].
	^ dropped isNotEmpty
]

{ #category : 'private - evaluating' }
BslReleaseTree >> errorsOf: aDocument [
	"For check 15 of the class comment: the error findings a validator without package organizer finds in aDocument, i.e. at level 1, inside the baseline only. A baseline that cannot even be validated has that as its error"

	^ [ (BslValidator on: aDocument) validate errors asArray ]
		  on: Error
		  do: [ :error |
			  { (BslFinding
				   errorKind: #unreadableBaseline
				   subject: aDocument baselineClassName
				   text: 'cannot be read: ' , error messageText) } ]
]

{ #category : 'private - evaluating' }
BslReleaseTree >> evaluate: aNode [
	"Check a dependency, its declaration checked already: repository (9, 10), tags (11-13), baseline loaded in the image (14), then its release state (15-21) on that baseline. Answer that baseline, telling its dependencies; nil after a failed check 1 to 14, so that its children are not read"

	| baseline |
	aNode isNotSupported ifTrue: [ ^ nil ].
	(self cloneAndFetch: aNode) ifFalse: [ ^ nil ].
	(self checkTagsOf: aNode) ifFalse: [ ^ nil ].
	baseline := self baselineDocumentOf: aNode.
	baseline ifNil: [
		aNode beNotSupported: ('{1} is not loaded in this image: a release works on the baselines of the image. Load it.' format:
			 { (self baselineNameOf: aNode) }).
		^ nil ].
	self evaluate: aNode releasing: baseline.
	^ baseline
]

{ #category : 'private - evaluating' }
BslReleaseTree >> evaluate: aNode releasing: aDocument [
	"Release-state checks 15 to 21 of the class comment, in this order: aDocument, the baseline that would be released, has no error at level 1 (15); the repository can be tagged now (16-19, isReady:); there are commits to release (20); the user may push them (21). Sets the state of aNode; its current version and commits are read first, so that every state can show them"

	| errors rights |
	self readCommitsOf: aNode.
	errors := self errorsOf: aDocument.
	errors ifNotEmpty: [
		aNode beWithErrors: errors first text.
		errors allButFirst do: [ :each | aNode addFinding: each ].
		^ self ].
	(self isReady: aNode) ifFalse: [ ^ self ].
	(aNode currentTag isNotNil and: [ aNode commits isEmpty ]) ifTrue: [ ^ aNode beUpToDate ].
	rights := access pushRightsOf: aNode projectUrl.
	rights = #denied ifTrue: [ ^ aNode beReadOnly ].
	rights = #unknown ifTrue: [ aNode beRightsUnknown ].
	aNode beNeedingRelease
]

{ #category : 'private - evaluating' }
BslReleaseTree >> evaluateRoot [
	"Check the root, which no parent declares nor pins: a clone holds it (it must be cloned already), checks 6, 10, 13 and 15 to 21 of the class comment. Answer the document I was given, whose dependencies are what will be released, whatever the state of the root"

	projectUrl ifNil: [
		root beNotReady:
			('no Iceberg repository of this image holds {1}: a release needs the clone of its repository to fetch, commit, create versions and push. Clone its repository in Iceberg, or add the clone you have.'
				 format: { document baselineClassName }).
		^ document ].
	(root repository isNotNil and: [ root repository isGitHub ]) ifFalse: [
		root beNotSupported: (self notOnGitHubReason: projectUrl).
		^ document ].
	(access isCloned: projectUrl) ifFalse: [
		root beNotReady:
			('no clone of {1} in Iceberg: a release needs it to fetch, commit, create versions and push. Clone it in Iceberg.' format: { projectUrl }).
		^ document ].
	(self fetch: root) ifFalse: [ ^ document ].
	(self checkTagsOf: root) ifFalse: [ ^ document ].
	self evaluate: root releasing: document.
	^ document
]

{ #category : 'private - evaluating' }
BslReleaseTree >> fetch: aNode [
	"Check 10 of the class comment. The repository is not ours: whatever the fetch fails with (no network, no access) becomes the state of aNode, not an error of the tree. Not fetched again when only the selection changed"

	fetching ifFalse: [ ^ true ].
	[ access fetch: aNode projectUrl ]
		on: Error
		do: [ :error |
			aNode beNotReady: 'cannot fetch: ' , error messageText.
			^ false ].
	^ true
]

{ #category : 'private - evaluating' }
BslReleaseTree >> hasUncommittedChanges: aNode [
	"Check 17 of the class comment; when it fails, aNode is not ready"

	(access hasUncommittedChanges: aNode projectUrl) ifFalse: [ ^ false ].
	aNode beNotReady:
		'the image has changes of its packages that are not committed: a version must hold everything that is released. Commit them, then push.'.
	^ true
]

{ #category : 'private - building' }
BslReleaseTree >> isCopy: aProjectName in: aDocument [

	^ aDocument declarations anySatisfy: [ :each |
		  each isProject and: [ each name = aProjectName and: [ each copySource isNotNil ] ] ]
]

{ #category : 'private - evaluating' }
BslReleaseTree >> isDetachedAtItsPin: aNode [
	"Check 16 of the class comment for a clone without branch: whether its head is exactly the version its parents pin (and the image changed nothing of it). Otherwise aNode is not ready"

	| current pinned |
	current := aNode currentTag ifNotNil: [ :tag | tag name ].
	pinned := aNode pinnedTagName.
	(current isNotNil and: [ current = pinned and: [ aNode commits isEmpty ] ]) ifTrue: [ ^ (self hasUncommittedChanges: aNode) not ].
	aNode beNotReady: ((current isNil or: [ pinned isNil or: [ current = pinned ] ])
		 ifTrue: [ 'no branch is checked out in its clone: a release commits and creates versions on a branch. Check out a branch.' ]
		 ifFalse: [
			 'its clone is at {1}, not on a branch nor at {2}, the version its parents pin: a release commits and creates versions on a branch. Check out a branch, or {2}.'
				 format: {
					 current.
					 pinned } ]).
	^ false
]

{ #category : 'private - evaluating' }
BslReleaseTree >> isReady: aNode [
	"Checks 16 to 19 of the class comment: a version would be put on the checked-out branch, so it must exist (16), hold everything of the image (17), be on the remote (18), and have all of the remote (19). Otherwise aNode is not ready, or behind. A clone without branch, detached exactly at the version its parents pin, is ready too: it has nothing to release"

	| url |
	url := aNode projectUrl.
	(access branchOf: url) ifNil: [ ^ self isDetachedAtItsPin: aNode ].
	(self hasUncommittedChanges: aNode) ifTrue: [ ^ false ].
	(access hasUnpushedCommits: url) ifTrue: [
		aNode beNotReady: 'its branch has commits that are not pushed: a version must point at a commit everyone can load. Push them.'.
		^ false ].
	(access isBehind: url) ifTrue: [
		aNode beBehind.
		^ false ].
	^ true
]

{ #category : 'selecting' }
BslReleaseTree >> isSelected: aNode [

	^ choices includesKey: aNode name
]

{ #category : 'private - building' }
BslReleaseTree >> literalRepositoryOf: aNode in: aDocument [
	"Declaration checks 2 to 4 of the class comment, after 1 (baselineDeclarationsOf:in:): the declarations of aNode send repository: with one and the same literal string, that a release can replace by another pin. Answer that string, or nil when aNode is not supported"

	| repositories parent strings |
	repositories := self repositoryMessagesIn: ((self baselineDeclarationsOf: aNode in: aDocument) ifNil: [ ^ nil ]).
	parent := aDocument baselineClassName.
	repositories ifEmpty: [
		^ self
			  notSupported: aNode
			  because:
				  ('{1} declares it without a repository, so a release has no version to replace. In {1}, add spec repository: ''github://owner/project:vX.Y.Z/path'' to its declaration.'
					   format: { parent }) ].
	(repositories allSatisfy: [ :each | each arguments first isLiteralNode and: [ each arguments first value isString ] ]) ifFalse: [
		^ self
			  notSupported: aNode
			  because:
				  ('{1} computes its repository instead of writing it as a string: a release replaces the repository by one with the new version, and would lose the computation. Write the repository as a literal string in {1}.'
					   format: { parent }) ].
	strings := (repositories collect: [ :each | each arguments first value ] as: Set) sorted.
	strings size = 1 ifFalse: [
		^ self
			  notSupported: aNode
			  because:
				  ('{1} declares it with several repositories ({2}): a release would not know which one to pin. Declare a single repository in {1}.'
					   format: {
						   parent.
						   (', ' join: strings) }) ].
	^ strings first
]

{ #category : 'private - evaluating' }
BslReleaseTree >> looksLikeVersion: aTagName [
	"For check 13 of the class comment: whether aTagName looks like a version, strict or not: 1.1, v2, V1.0.0-rc1. Other tags (release-3, stable) are left alone"

	| digits |
	digits := (aTagName isNotEmpty and: [ 'vV' includes: aTagName first ])
		          ifTrue: [ aTagName allButFirst ]
		          ifFalse: [ aTagName ].
	^ digits isNotEmpty and: [ digits first between: $0 and: $9 ]
]

{ #category : 'accessing' }
BslReleaseTree >> nodeNamed: aProjectName [

	^ nodes at: aProjectName ifAbsent: [ nil ]
]

{ #category : 'accessing' }
BslReleaseTree >> nodes [
	"One node per project, the root first, then in the order they were met, breadth first"

	^ nodes values
]

{ #category : 'private - evaluating' }
BslReleaseTree >> notOnGitHubReason: aRepositoryString [
	"Check 6 of the class comment, for a dependency and for the root"

	^ 'its repository, {1}, is not on GitHub: only projects on GitHub can be released for now.' format: { aRepositoryString }
]

{ #category : 'private - building' }
BslReleaseTree >> notSupported: aNode because: aReason [
	"Answer nil, for the methods that answer nil when aNode is not supported"

	aNode beNotSupported: aReason.
	^ nil
]

{ #category : 'tags' }
BslReleaseTree >> plan [
	"The steps releasing the projects selected with their tags, bottom-up (BslReleasePlan)"

	^ BslReleasePlan onTree: self
]

{ #category : 'private - building' }
BslReleaseTree >> projectNameOfClass: aClassName [
	"The name of the project whose baseline class is aClassName: the class without its prefix"

	^ (aClassName beginsWith: 'BaselineOf')
		  ifTrue: [ aClassName allButFirst: 'BaselineOf' size ]
		  ifFalse: [ aClassName ]
]

{ #category : 'tags' }
BslReleaseTree >> proposedTagsOf: aNode [
	"The tags proposed to release aNode with, the default first: the next patch, minor and major versions after its current version; v1.0.0, v0.1.0 and v0.0.1 for a first release"

	| current |
	current := aNode currentTag ifNil: [ ^ #( 'v1.0.0' 'v0.1.0' 'v0.0.1' ) ] ifNotNil: [ :tag | tag semanticVersion ].
	^ {
		  (current major -> current minor -> (current patch + 1)).
		  (current major -> (current minor + 1) -> 0).
		  (current major + 1 -> 0 -> 0) } collect: [ :each |
			  'v{1}.{2}.{3}' format: {
				  each key key.
				  each key value.
				  each value } ]
]

{ #category : 'private - building' }
BslReleaseTree >> readAgain [
	"Read the tree again after a change of selection, from the repositories as last fetched"

	fetching := false.
	self buildTree
]

{ #category : 'private - evaluating' }
BslReleaseTree >> readCommitsOf: aNode [
	"For check 20 of the class comment: give aNode its highest vX.Y.Z tag and the commits after it. Without such a tag, it has no commits listed and needs a first release"

	| current |
	current := access currentVersionTagOf: aNode projectUrl.
	aNode currentTag: current.
	aNode commits: (current ifNil: [ #(  ) ] ifNotNil: [ access commitsOf: aNode projectUrl since: current name ])
]

{ #category : 'tags' }
BslReleaseTree >> refusalOf: aTagName for: aNode [
	"Why aNode cannot be released as aTagName, nil when it can: the tag must be a strict vX.Y.Z (the only tags a release reads), new in its repository, and after its current version (Metacello takes the highest)"

	| version current |
	version := (IceTag named: aTagName inRepository: nil) semanticVersion.
	version ifNil: [ ^ aTagName , ' is not vX.Y.Z' ].
	((access tagsOf: aNode projectUrl) anySatisfy: [ :each | each name = aTagName ]) ifTrue: [ ^ aTagName , ' already exists' ].
	current := aNode currentTag ifNil: [ ^ nil ].
	current semanticVersion < version ifFalse: [
		^ '{1} is not after {2}' format: {
			  aTagName.
			  current name } ].
	^ nil
]

{ #category : 'private - building' }
BslReleaseTree >> repositoryMessagesIn: declarations [
	"The repository: messages of the blocks of declarations"

	^ declarations flatCollect: [ :each |
		  each node arguments last allChildren select: [ :node | node isMessage and: [ node selector = #repository: ] ] ]
]

{ #category : 'accessing' }
BslReleaseTree >> root [

	^ root
]

{ #category : 'tags' }
BslReleaseTree >> runner [
	"A BslReleaseRunner making the steps of my plan as it is now, through my access"

	^ BslReleaseRunner plan: self plan access: access
]

{ #category : 'selecting' }
BslReleaseTree >> selectForRelease: aNode [
	"Choose to release aNode, a project needing a release, with its first proposed tag. Its dependencies are then those of its checked-out commit, what will be released: the tree is read again, without fetching"

	aNode isSelectable ifFalse: [
		^ self error: ('{1} cannot be released: {2}' format: {
			   aNode name.
			   aNode stateText }) ].
	choices at: aNode name put: (self proposedTagsOf: aNode) first.
	self readAgain
]

{ #category : 'initialization' }
BslReleaseTree >> setDocument: aDocument projectUrl: aProjectUrl access: aRepositoryAccess [

	document := aDocument.
	projectUrl := aProjectUrl.
	access := aRepositoryAccess.
	choices := OrderedDictionary new.
	fetching := true
]

{ #category : 'selecting' }
BslReleaseTree >> tag: aNode as: aTagName [
	"Release aNode, selected, as aTagName, which refusalOf:for: accepts"

	(self isSelected: aNode) ifFalse: [ ^ self error: aNode name , ' is not selected' ].
	(self refusalOf: aTagName for: aNode) ifNotNil: [ :refusal | ^ self error: refusal ].
	choices at: aNode name put: aTagName
]

{ #category : 'selecting' }
BslReleaseTree >> tagOf: aNode [
	"The tag chosen to release aNode with, nil when it is not selected"

	^ choices at: aNode name ifAbsent: [ nil ]
]

{ #category : 'private - evaluating' }
BslReleaseTree >> versionFrom: someNumbers [
	"The version whose leading numbers are someNumbers, the missing ones taken as 0"

	| numbers |
	numbers := someNumbers asArray , #( 0 0 0 ) first: 3.
	^ IceSemanticVersion major: numbers first minor: numbers second patch: numbers third
]

{ #category : 'private - evaluating' }
BslReleaseTree >> versionReadIn: aTagName [
	"For check 13 of the class comment: the version a tag that looks like one stands for, read leniently: its leading numbers, up to three, the missing ones taken as 0, and what follows them ignored. v0.10 reads as 0.10.0, v2 as 2.0.0, V1.0.0-rc1 as 1.0.0"

	| digits numbers |
	digits := ('vV' includes: aTagName first)
		          ifTrue: [ aTagName allButFirst ]
		          ifFalse: [ aTagName ].
	numbers := OrderedCollection new.
	(digits splitOn: $.) do: [ :each |
		| stop leading |
		stop := each findFirst: [ :character | (character between: $0 and: $9) not ].
		leading := stop = 0
			           ifTrue: [ each ]
			           ifFalse: [ each first: stop - 1 ].
		leading ifNotEmpty: [ numbers add: leading asNumber ].
		(numbers size = 3 or: [ stop > 0 ]) ifTrue: [ ^ self versionFrom: numbers ] ].
	^ self versionFrom: numbers
]
