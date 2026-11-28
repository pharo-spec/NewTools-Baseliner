"
I am the dependency tree of a project to release: one `BslReleaseNode` per project, the root and every project its baseline depends on, transitively, each with its state in a release (up to date, needs release, not ready, behind, read only, has errors, not supported yet).

I read the repositories through a `BslRepositoryAccess`: I clone the dependencies this machine has no clone of, fetch every repository, read the tags, the commits since the latest version tag, the baselines, and ask for push rights.

## Examples

```
BslReleaseTree exampleRecorded
```

## Design Rationale

- Only well-behaved projects can be released (phase 1 of the release plan): declared with `spec baseline: 'X' with: [ spec repository: 'github://owner/repo:vX.Y.Z/path' ]`, a literal repository the release can pin again, on GitHub, pinned to a strict `vX.Y.Z` tag, in a repository whose tags that look like versions are all strict, and whose baseline has no error at level 1. Any other project is not supported yet, with the reason, and its parents keep their pin.
- The dependencies of a project being released (`releasing:`) are read at its checked-out commit, what will be released; those of the others at the tag their parents pin, what their parents load. The root is always read from the document I am given.
- Breadth first: a project shared by several parents is met first through the one nearest to the root. Pinned to different tags by different parents, it is not supported: which of them to release against is a resolution, left to MVS in phase 2.
- The state of a node is decided in a fixed order: not supported, has errors, not ready, behind, up to date, read only, needs release. Unknown push rights do not prevent a release: they mark the node with a warning.
- A repository that fails to clone or fetch makes its node not ready, with the error: the repositories are not ours.

## Usage

Created with `on:projectUrl:access:`, given the projects to release with `releasing:`, then `build` reads everything, once: build a new tree to read the repositories again. `root`, `nodes` and `nodeNamed:` answer the result. Building talks to git and GitHub through the access, and may take a while.
"
Class {
	#name : 'BslReleaseTree',
	#superclass : 'Object',
	#instVars : [
		'document',
		'projectUrl',
		'access',
		'releasing',
		'root',
		'nodes'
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

	^ 'spec baseline: ''{1}'' with: [ spec repository: ''{2}:{3}/src'' ].' format: {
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
			, 'spec baseline: ''Shapes'' with: [ spec repository: ''gitlab://pharo-contributions/Shapes:v1.0.0'' ].'.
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
BslReleaseTree class >> on: aDocument projectUrl: aProjectUrl access: aRepositoryAccess [
	"The tree of the project whose baseline is aDocument, in the repository aProjectUrl (github://owner/name), read through aRepositoryAccess. Nothing is read before build"

	^ self new
		  setDocument: aDocument projectUrl: aProjectUrl access: aRepositoryAccess;
		  yourself
]

{ #category : 'private - building' }
BslReleaseTree >> addDependenciesOf: aNode from: aDocument to: aQueue [
	"Add the projects aDocument depends on as the children of aNode; queue each new one with the baseline that tells its own dependencies"

	(self dependencyNamesIn: aDocument) do: [ :each |
		| declared child |
		declared := BslReleaseNode named: each.
		self declare: declared in: aDocument.
		child := nodes at: each ifAbsent: [ nil ].
		child
			ifNil: [
				child := declared.
				nodes at: each put: child.
				aQueue add: child -> (self evaluate: child) ]
			ifNotNil: [ self check: child declaredBy: aNode as: declared ].
		aNode addChild: child ]
]

{ #category : 'private - building' }
BslReleaseTree >> baselineDeclarationsOf: aNode in: aDocument [
	"The declarations of aNode in aDocument when they are all baseline:with: with a block, the form a release can edit. Otherwise nil, and aNode is not supported"

	| declarations |
	declarations := aDocument declarations select: [ :each | each isProject and: [ each name = aNode name ] ].
	(declarations isNotEmpty and: [
		 declarations allSatisfy: [ :each | each node selector = #baseline:with: and: [ each node arguments last isBlock ] ] ])
		ifFalse: [ ^ self notSupported: aNode because: 'not declared with baseline:with:' ].
	^ declarations
]

{ #category : 'private - evaluating' }
BslReleaseTree >> baselineOf: aNode at: aTagName [
	"The baseline of aNode at aTagName, at its checked-out commit when aTagName is nil; nil when there is none"

	| definitions |
	definitions := aTagName
		               ifNil: [ access baselineNamed: aNode name of: aNode projectUrl ]
		               ifNotNil: [ access baselineNamed: aNode name of: aNode projectUrl at: aTagName ].
	^ definitions ifNotNil: [ BslBaselineDocument onDefinitions: definitions origin: BslOrigin new ]
]

{ #category : 'building' }
BslReleaseTree >> build [
	"Read the root and its dependencies, breadth first, so that a project shared by several parents is first met through the one nearest to the root. Clones the dependencies missing on this machine and fetches every repository"

	| queue |
	nodes := OrderedDictionary new.
	root := BslReleaseNode named: (document baselineClassName allButFirst: 'BaselineOf' size).
	root repository: (BslRepositoryDescription fromString: projectUrl).
	nodes at: root name put: root.
	queue := OrderedCollection with: root -> self evaluateRoot.
	[ queue isEmpty ] whileFalse: [
		| next |
		next := queue removeFirst.
		next value ifNotNil: [ :baseline | self addDependenciesOf: next key from: baseline to: queue ] ]
]

{ #category : 'private - building' }
BslReleaseTree >> check: aNode declaredBy: aParent as: aDeclaredNode [
	"aNode, met already, is declared again by aParent as aDeclaredNode: a parent that cannot be pinned again, or a different pin, makes it unsupported"

	aDeclaredNode isNotSupported ifTrue: [ ^ aNode beNotSupported: aDeclaredNode reason ].
	aNode pinnedTagName = aDeclaredNode pinnedTagName ifTrue: [ ^ self ].
	aNode beNotSupported: ('pinned to {1} by {2} and {3} by {4}' format: {
		 aNode pinnedTagName.
		 aNode parents first name.
		 aDeclaredNode pinnedTagName.
		 aParent name })
]

{ #category : 'private - evaluating' }
BslReleaseTree >> checkTagsOf: aNode [
	"Whether the tags of aNode are as a release needs them: the tag its parents pin is a vX.Y.Z tag, and every tag that looks like a version is one. Otherwise aNode is not supported"

	| tags pinned loose |
	tags := access tagsOf: aNode projectUrl.
	pinned := aNode pinnedTagName.
	pinned ifNotNil: [
		| tag |
		tag := tags detect: [ :each | each name = pinned ] ifNone: [
			       aNode beNotSupported: ('follows {1}, not a tag' format: { pinned }).
			       ^ false ].
		tag isVersionTag ifFalse: [
			aNode beNotSupported: ('pinned to tag {1}, not vX.Y.Z' format: { pinned }).
			^ false ] ].
	loose := tags detect: [ :each | (self looksLikeVersion: each name) and: [ each isVersionTag not ] ] ifNone: [ nil ].
	loose ifNotNil: [
		aNode beNotSupported: ('tag {1} is not vX.Y.Z' format: { loose name }).
		^ false ].
	^ true
]

{ #category : 'private - evaluating' }
BslReleaseTree >> cloneAndFetch: aNode [
	"Clone the repository of aNode when this machine has none, as Metacello would, then fetch it. Whether it went well; otherwise aNode is not ready"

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
	"Set the repository of aNode as aDocument declares it, or why the release does not support it: one literal GitHub repository naming a version"

	| string description |
	string := self literalRepositoryOf: aNode in: aDocument.
	string ifNil: [ ^ self ].
	description := BslRepositoryDescription fromString: string.
	description ifNil: [ ^ aNode beNotSupported: 'repository not understood: ' , string ].
	aNode repository: description.
	description isGitHub ifFalse: [ ^ aNode beNotSupported: 'not on GitHub: ' , string ].
	description version ifNil: [ ^ aNode beNotSupported: 'follows the default branch' ]
]

{ #category : 'private - building' }
BslReleaseTree >> dependencyNamesIn: aDocument [
	"The projects aDocument declares under the profile of this image; none when its version cannot be built (its errors say why)"

	| version |
	version := [ aDocument currentVersion ]
		           on: Error
		           do: [ ^ #(  ) ].
	^ (version projects ifNil: [ #(  ) ]) collect: [ :each | each name ]
]

{ #category : 'private - evaluating' }
BslReleaseTree >> errorTextsOf: aDocument [
	"The texts of the errors the Baseliner finds in aDocument at level 1, inside the baseline"

	^ [ (BslValidator on: aDocument) validate errors collect: [ :each | each text ] ]
		  on: Error
		  do: [ :error | { ('cannot be read: ' , error messageText) } ]
]

{ #category : 'private - evaluating' }
BslReleaseTree >> evaluate: aNode [
	"Set the state of aNode, a dependency, and answer the baseline telling its dependencies: at its checked-out commit when it is released, at the tag its parents pin otherwise. Nil when it cannot be read"

	| checkedOut |
	aNode isNotSupported ifTrue: [ ^ nil ].
	(self cloneAndFetch: aNode) ifFalse: [ ^ nil ].
	(self checkTagsOf: aNode) ifFalse: [ ^ nil ].
	checkedOut := self baselineOf: aNode at: nil.
	checkedOut ifNil: [
		aNode beNotSupported: ('no BaselineOf{1} at the checked-out commit' format: { aNode name }).
		^ nil ].
	self evaluate: aNode releasing: checkedOut.
	^ (releasing includes: aNode name)
		  ifTrue: [ checkedOut ]
		  ifFalse: [ self baselineOf: aNode at: aNode pinnedTagName ]
]

{ #category : 'private - evaluating' }
BslReleaseTree >> evaluate: aNode releasing: aDocument [
	"Set the state of aNode, which would release the baseline aDocument, from what its repository answers"

	| errors rights |
	self readCommitsOf: aNode.
	errors := self errorTextsOf: aDocument.
	errors ifNotEmpty: [ ^ aNode beWithErrors: errors first ].
	(self isReady: aNode) ifFalse: [ ^ self ].
	(aNode latestTag isNotNil and: [ aNode commits isEmpty ]) ifTrue: [ ^ aNode beUpToDate ].
	rights := access pushRightsOf: aNode projectUrl.
	rights = #denied ifTrue: [ ^ aNode beReadOnly ].
	rights = #unknown ifTrue: [ aNode beRightsUnknown ].
	aNode beNeedingRelease
]

{ #category : 'private - evaluating' }
BslReleaseTree >> evaluateRoot [
	"Set the state of the root, and answer the baseline telling its dependencies: always the document, which is what will be released or committed"

	(root repository isNotNil and: [ root repository isGitHub ]) ifFalse: [
		root beNotSupported: 'not on GitHub: ' , projectUrl.
		^ document ].
	(access isCloned: projectUrl) ifFalse: [
		root beNotReady: 'no clone of ' , projectUrl.
		^ document ].
	(self fetch: root) ifFalse: [ ^ document ].
	(self checkTagsOf: root) ifFalse: [ ^ document ].
	self evaluate: root releasing: document.
	^ document
]

{ #category : 'private - evaluating' }
BslReleaseTree >> fetch: aNode [
	"The repository is not ours: whatever a fetch fails with (no network, no access) is the state of aNode"

	[ access fetch: aNode projectUrl ]
		on: Error
		do: [ :error |
			aNode beNotReady: 'cannot fetch: ' , error messageText.
			^ false ].
	^ true
]

{ #category : 'private - evaluating' }
BslReleaseTree >> isReady: aNode [
	"Whether the checked-out branch of aNode can be tagged: committed, pushed, and up to date with its remote. Otherwise aNode is not ready, or behind"

	| url |
	url := aNode projectUrl.
	(access branchOf: url) ifNil: [
		aNode beNotReady: 'no branch checked out'.
		^ false ].
	(access hasUncommittedChanges: url) ifTrue: [
		aNode beNotReady: 'changes not committed in the image'.
		^ false ].
	(access hasUnpushedCommits: url) ifTrue: [
		aNode beNotReady: 'commits not pushed'.
		^ false ].
	(access isBehind: url) ifTrue: [
		aNode beBehind.
		^ false ].
	^ true
]

{ #category : 'private - building' }
BslReleaseTree >> literalRepositoryOf: aNode in: aDocument [
	"The repository string of aNode when aDocument declares it with baseline:with: and one literal repository, that a release can pin again. Otherwise nil, and aNode is not supported"

	| repositories |
	repositories := self repositoryMessagesIn: ((self baselineDeclarationsOf: aNode in: aDocument) ifNil: [ ^ nil ]).
	repositories ifEmpty: [ ^ self notSupported: aNode because: 'declared without a repository' ].
	(repositories allSatisfy: [ :each | each arguments first isLiteralNode and: [ each arguments first value isString ] ]) ifFalse: [
		^ self notSupported: aNode because: 'its repository is computed' ].
	(repositories collect: [ :each | each arguments first value ] as: Set) size = 1 ifFalse: [
		^ self notSupported: aNode because: 'declared with several repositories' ].
	^ repositories first arguments first value
]

{ #category : 'private - evaluating' }
BslReleaseTree >> looksLikeVersion: aTagName [
	"Whether aTagName looks like a version, with or without its v: 1.1, v2, V1.0.0-rc1"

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

{ #category : 'private - building' }
BslReleaseTree >> notSupported: aNode because: aReason [
	"Answer nil, for the methods that answer nil when aNode is not supported"

	aNode beNotSupported: aReason.
	^ nil
]

{ #category : 'private - evaluating' }
BslReleaseTree >> readCommitsOf: aNode [
	"Give aNode its latest version tag and the commits after it, all its commits being unknown when it has no version tag"

	| latest |
	latest := access latestVersionTagOf: aNode projectUrl.
	aNode latestTag: latest.
	aNode commits: (latest ifNil: [ #(  ) ] ifNotNil: [ access commitsOf: aNode projectUrl since: latest name ])
]

{ #category : 'accessing' }
BslReleaseTree >> releasing: projectNames [
	"The projects chosen to be released: their dependencies are read at their checked-out commit, the others' at the tag their parents pin"

	releasing := projectNames asSet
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

{ #category : 'initialization' }
BslReleaseTree >> setDocument: aDocument projectUrl: aProjectUrl access: aRepositoryAccess [

	document := aDocument.
	projectUrl := aProjectUrl.
	access := aRepositoryAccess.
	releasing := Set new
]
