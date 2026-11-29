"
I test `BslReleaseTree` on a recorded access: the states of the root and of its dependencies, the projects not supported and why, where the dependencies are read from, shared dependencies and cycles.
"
Class {
	#name : 'BslReleaseTreeTest',
	#superclass : 'TestCase',
	#instVars : [
		'access'
	],
	#category : 'NewTools-Baseliner-Release-Tests',
	#package : 'NewTools-Baseliner-Release-Tests'
}

{ #category : 'helpers' }
BslReleaseTreeTest >> baselineOf: aProjectName declaring: aString [

	^ BslBaselineDocument
		  tonelNamed: 'BaselineOf' , aProjectName
		  withMethods: { (BslBaselineDocument baselineMethodDeclaring: ('spec package: ''{1}-Core''. {2}' format: {
			    aProjectName.
			    aString })) }
]

{ #category : 'helpers' }
BslReleaseTreeTest >> clapNeedingRelease [
	"Clap: two commits after v1.0.0, depending on nothing"

	self
		project: 'Clap'
		commits: #( 'First' 'Fix the parser' 'Add an option' )
		tags: { ('v1.0.0' -> 1) }
		declaring: ''
]

{ #category : 'helpers' }
BslReleaseTreeTest >> clapTree [
	"A tree whose Clap needs a release after v1.0.0"

	self clapNeedingRelease.
	^ self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')
]

{ #category : 'helpers' }
BslReleaseTreeTest >> pin: aProjectName at: aTagName [
	"The declaration of a well-behaved dependency on aProjectName, pinned to aTagName"

	^ 'spec baseline: ''{1}'' with: [ spec repository: ''{2}:{3}/src'' ].' format: {
		  aProjectName.
		  (self urlOf: aProjectName).
		  aTagName }
]

{ #category : 'helpers' }
BslReleaseTreeTest >> project: aProjectName commits: subjectLines tags: tagIndexes declaring: aString [
	"Record aProjectName: its history, its tags (tag name -> index of its commit) and its baseline, the same at its head and at every tag"

	| url baseline |
	url := self urlOf: aProjectName.
	baseline := self baselineOf: aProjectName declaring: aString.
	access repository: url commits: subjectLines.
	tagIndexes do: [ :each |
		access repository: url tag: each key at: each value.
		access repository: url baseline: baseline at: each key ].
	access repository: url baseline: baseline
]

{ #category : 'helpers' }
BslReleaseTreeTest >> reasonOfClapDeclaredAs: aString [
	"The state and reason of Clap, declared by the root with aString"

	| clap |
	clap := (self treeDeclaring: aString) nodeNamed: 'Clap'.
	self assert: clap state equals: #notSupported.
	self deny: clap isSelectable.
	^ clap reason
]

{ #category : 'helpers' }
BslReleaseTreeTest >> rootDeclaring: aString [
	"The root document, the baseline of Root, recorded as released as v1.0.0 with nothing after"

	self
		project: 'Root'
		commits: #( 'First' )
		tags: { ('v1.0.0' -> 1) }
		declaring: aString.
	^ BslBaselineDocument onTonelString: (self baselineOf: 'Root' declaring: aString)
]

{ #category : 'running' }
BslReleaseTreeTest >> setUp [

	super setUp.
	access := BslRecordedRepositoryAccess new
]

{ #category : 'tests - selection' }
BslReleaseTreeTest >> testAProjectNoLongerSelectableIsDeselected [

	| tree |
	self clapNeedingRelease.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	tree selectForRelease: (tree nodeNamed: 'Clap').
	access beDirty: (self urlOf: 'Clap').
	tree build.
	self deny: (tree isSelected: (tree nodeNamed: 'Clap'))
]

{ #category : 'tests' }
BslReleaseTreeTest >> testBuildAgainReadsTheRepositoriesAgain [

	| tree |
	self clapNeedingRelease.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	access beDirty: (self urlOf: 'Clap').
	tree build.
	self assert: (tree nodeNamed: 'Clap') stateText equals: 'not ready: changes not committed in the image'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testChildrenOfAProjectNotReleasedAtItsPinnedTag [

	| tree |
	self
		project: 'Commander'
		commits: #( 'First' )
		tags: { ('v2.0.0' -> 1) }
		declaring: ''.
	self
		project: 'Clap'
		commits: #( 'First' 'Use Commander' )
		tags: { ('v1.0.0' -> 1) }
		declaring: ''.
	access repository: (self urlOf: 'Clap') baseline: (self baselineOf: 'Clap' declaring: (self pin: 'Commander' at: 'v2.0.0')).
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	self assert: (tree nodeNamed: 'Clap') children isEmpty.
	self assert: (tree nodeNamed: 'Commander') isNil
]

{ #category : 'tests - selection' }
BslReleaseTreeTest >> testChildrenOfAProjectReleasedAtItsCheckedOutCommit [

	| tree |
	self
		project: 'Commander'
		commits: #( 'First' )
		tags: { ('v2.0.0' -> 1) }
		declaring: ''.
	self
		project: 'Clap'
		commits: #( 'First' 'Use Commander' )
		tags: { ('v1.0.0' -> 1) }
		declaring: ''.
	access repository: (self urlOf: 'Clap') baseline: (self baselineOf: 'Clap' declaring: (self pin: 'Commander' at: 'v2.0.0')).
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	self assert: (tree nodeNamed: 'Clap') children isEmpty.
	tree selectForRelease: (tree nodeNamed: 'Clap').
	self assert: (tree nodeNamed: 'Clap') children asArray equals: { (tree nodeNamed: 'Commander') }
]

{ #category : 'tests - selection errors' }
BslReleaseTreeTest >> testChoosingARefusedTagRaisesError [

	| tree |
	self clapNeedingRelease.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	tree selectForRelease: (tree nodeNamed: 'Clap').
	self should: [ tree tag: (tree nodeNamed: 'Clap') as: 'v1.0.0' ] raise: Error
]

{ #category : 'tests - tags' }
BslReleaseTreeTest >> testChoosingATag [

	| tree |
	tree := self clapTree.
	tree selectForRelease: (tree nodeNamed: 'Clap').
	tree tag: (tree nodeNamed: 'Clap') as: 'v1.1.0'.
	self assert: (tree tagOf: (tree nodeNamed: 'Clap')) equals: 'v1.1.0'
]

{ #category : 'tests - selection errors' }
BslReleaseTreeTest >> testChoosingATagOfAProjectNotSelectedRaisesError [

	| tree |
	self clapNeedingRelease.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	self should: [ tree tag: (tree nodeNamed: 'Clap') as: 'v1.1.0' ] raise: Error
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testComputedRepository [

	self clapNeedingRelease.
	self
		assert: (self reasonOfClapDeclaredAs:
			 'spec baseline: ''Clap'' with: [ spec repository: ''github://pharo-contributions/Clap:'' , ''v1.0.0/src'' ].')
		equals: 'its repository is computed'
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testDeclaredWithProject [

	self clapNeedingRelease.
	self
		assert: (self reasonOfClapDeclaredAs:
			 'spec project: ''Clap'' with: [ spec className: ''BaselineOfClap''; repository: ''github://pharo-contributions/Clap:v1.0.0/src'' ].')
		equals: 'not declared with baseline:with:'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testDependencyBehind [

	| clap |
	self clapNeedingRelease.
	access beBehind: (self urlOf: 'Clap').
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')) nodeNamed: 'Clap'.
	self assert: clap state equals: #behind.
	self deny: clap isSelectable
]

{ #category : 'tests' }
BslReleaseTreeTest >> testDependencyCycleIsReadOnce [

	| tree |
	self
		project: 'Clap'
		commits: #( 'First' )
		tags: { ('v1.0.0' -> 1) }
		declaring: (self pin: 'Commander' at: 'v2.0.0').
	self
		project: 'Commander'
		commits: #( 'First' )
		tags: { ('v2.0.0' -> 1) }
		declaring: (self pin: 'Clap' at: 'v1.0.0').
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	self assert: (tree nodeNamed: 'Commander') children asArray equals: { (tree nodeNamed: 'Clap') }.
	self assert: tree nodes size equals: 3
]

{ #category : 'tests' }
BslReleaseTreeTest >> testDependencyIsFetched [

	self clapNeedingRelease.
	self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	self assert: (access fetches includes: (self urlOf: 'Clap'))
]

{ #category : 'tests' }
BslReleaseTreeTest >> testDependencyNeedsRelease [

	| clap |
	self clapNeedingRelease.
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')) nodeNamed: 'Clap'.
	self assert: clap state equals: #needsRelease.
	self assert: clap isSelectable.
	self assert: clap pinnedTagName equals: 'v1.0.0'.
	self assert: clap latestTag name equals: 'v1.0.0'.
	self assert: clap commits asArray equals: #( 'Add an option' 'Fix the parser' ).
	self assert: clap stateText equals: 'needs release: 2 commits after v1.0.0'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testDependencyNotReadyWithChangesNotCommitted [

	| clap |
	self clapNeedingRelease.
	access beDirty: (self urlOf: 'Clap').
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')) nodeNamed: 'Clap'.
	self assert: clap state equals: #notReady.
	self deny: clap isSelectable.
	self assert: clap reason equals: 'changes not committed in the image'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testDependencyNotReadyWithCommitsNotPushed [

	| clap |
	self clapNeedingRelease.
	access beUnpushed: (self urlOf: 'Clap').
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')) nodeNamed: 'Clap'.
	self assert: clap state equals: #notReady.
	self assert: clap reason equals: 'commits not pushed'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testDependencyNotReadyWithoutBranch [

	| clap |
	self clapNeedingRelease.
	access repository: (self urlOf: 'Clap') branch: nil.
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')) nodeNamed: 'Clap'.
	self assert: clap state equals: #notReady.
	self assert: clap reason equals: 'no branch checked out'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testDependencyReadOnly [

	| clap |
	self clapNeedingRelease.
	access repository: (self urlOf: 'Clap') pushRights: #denied.
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')) nodeNamed: 'Clap'.
	self assert: clap state equals: #readOnly.
	self deny: clap isSelectable.
	self assert: clap stateText equals: 'read only: 2 commits after v1.0.0'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testDependencyUpToDate [

	| tree |
	self
		project: 'Clap'
		commits: #( 'First' )
		tags: { ('v1.0.0' -> 1) }
		declaring: ''.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	self assert: tree root children asArray equals: { (tree nodeNamed: 'Clap') }.
	self assert: (tree nodeNamed: 'Clap') state equals: #upToDate.
	self deny: (tree nodeNamed: 'Clap') isSelectable
]

{ #category : 'tests' }
BslReleaseTreeTest >> testDependencyWithErrors [

	| clap |
	self clapNeedingRelease.
	access
		repository: (self urlOf: 'Clap')
		baseline: (self baselineOf: 'Clap' declaring: 'spec package: ''Clap-Tests'' with: [ spec requires: #( ''Clap-Missing'' ) ].').
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')) nodeNamed: 'Clap'.
	self assert: clap state equals: #hasErrors.
	self deny: clap isSelectable.
	self assert: (clap reason includesSubstring: 'Clap-Missing')
]

{ #category : 'tests' }
BslReleaseTreeTest >> testDependencyWithUnknownRights [

	| clap |
	self clapNeedingRelease.
	access repository: (self urlOf: 'Clap') pushRights: #unknown.
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')) nodeNamed: 'Clap'.
	self assert: clap isSelectable.
	self assert: clap isRightsUnknown.
	self assert: clap stateText equals: 'needs release: 2 commits after v1.0.0 (push rights unknown)'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testDependencyWithoutBaselineAtItsHead [

	| clap |
	self clapNeedingRelease.
	access repository: (self urlOf: 'Clap') baseline: (self baselineOf: 'Other' declaring: '').
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')) nodeNamed: 'Clap'.
	self assert: clap state equals: #notSupported.
	self assert: clap reason equals: 'no BaselineOfClap at the checked-out commit'
]

{ #category : 'tests - selection' }
BslReleaseTreeTest >> testDeselecting [

	| tree |
	self clapNeedingRelease.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	tree selectForRelease: (tree nodeNamed: 'Clap').
	tree deselectForRelease: (tree nodeNamed: 'Clap').
	self deny: (tree isSelected: (tree nodeNamed: 'Clap')).
	self assert: (tree tagOf: (tree nodeNamed: 'Clap')) isNil
]

{ #category : 'tests' }
BslReleaseTreeTest >> testDetailText [

	| tree |
	self clapNeedingRelease.
	access repository: (self urlOf: 'Clap') pushRights: #unknown.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	self assert: tree root detailText equals: 'v1.0.0'.
	self assert: (tree nodeNamed: 'Clap') detailText equals: '2 commits after v1.0.0 (push rights unknown)'
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testFollowsBranch [

	self clapNeedingRelease.
	self assert: (self reasonOfClapDeclaredAs: (self pin: 'Clap' at: 'master')) equals: 'follows master, not a tag'
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testFollowsDefaultBranch [

	self
		assert:
		(self reasonOfClapDeclaredAs: 'spec baseline: ''Clap'' with: [ spec repository: ''github://pharo-contributions/Clap/src'' ].')
		equals: 'follows the default branch'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testMissingCloneIsCloned [

	| clap |
	self clapNeedingRelease.
	access beNotCloned: (self urlOf: 'Clap').
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')) nodeNamed: 'Clap'.
	self assert: access clones asArray equals: { (self urlOf: 'Clap') }.
	self assert: clap state equals: #needsRelease
]

{ #category : 'tests - tags' }
BslReleaseTreeTest >> testNoRefusalOfANewTag [

	| tree |
	tree := self clapTree.
	self assert: (tree refusalOf: 'v1.3.0' for: (tree nodeNamed: 'Clap')) isNil
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testNotOnGitHub [

	self
		assert: (self reasonOfClapDeclaredAs:
			 'spec baseline: ''Clap'' with: [ spec repository: ''gitlab://pharo-contributions/Clap:v1.0.0/src'' ].')
		equals: 'not on GitHub: gitlab://pharo-contributions/Clap:v1.0.0/src'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testOnAccessFindsTheRepositoryOfTheRoot [

	| tree |
	tree := BslReleaseTree on: (self rootDeclaring: '') access: access.
	tree build.
	self assert: tree root projectUrl equals: (self urlOf: 'Root').
	self assert: tree root state equals: #upToDate
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testPinnedToAnotherTagForm [

	self clapNeedingRelease.
	access repository: (self urlOf: 'Clap') tag: 'release-3' at: 2.
	self assert: (self reasonOfClapDeclaredAs: (self pin: 'Clap' at: 'release-3')) equals: 'pinned to tag release-3, not vX.Y.Z'
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testPinnedToDifferentTags [

	| tree |
	self
		project: 'Commander'
		commits: #( 'First' 'Second' )
		tags: {
			('v1.0.0' -> 1).
			('v2.0.0' -> 2) }
		declaring: ''.
	self
		project: 'Clap'
		commits: #( 'First' )
		tags: { ('v1.0.0' -> 1) }
		declaring: (self pin: 'Commander' at: 'v1.0.0').
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0') , (self pin: 'Commander' at: 'v2.0.0').
	self assert: (tree nodeNamed: 'Commander') state equals: #notSupported.
	self assert: (tree nodeNamed: 'Commander') reason equals: 'pinned to v2.0.0 by Root and v1.0.0 by Clap'
]

{ #category : 'tests - tags' }
BslReleaseTreeTest >> testProposedTags [

	| tree |
	tree := self clapTree.
	self assert: (tree proposedTagsOf: (tree nodeNamed: 'Clap')) asArray equals: #( 'v1.0.1' 'v1.1.0' 'v2.0.0' )
]

{ #category : 'tests - tags' }
BslReleaseTreeTest >> testProposedTagsWithoutVersionTag [

	| tree |
	self
		project: 'Root'
		commits: #( 'First' )
		tags: #(  )
		declaring: ''.
	tree := self treeOn: (BslBaselineDocument onTonelString: (self baselineOf: 'Root' declaring: '')).
	self assert: (tree proposedTagsOf: tree root) asArray equals: #( 'v1.0.0' 'v0.1.0' 'v0.0.1' )
]

{ #category : 'tests - tags' }
BslReleaseTreeTest >> testRefusalOfAMalformedTag [

	| tree |
	tree := self clapTree.
	self assert: (tree refusalOf: '1.2' for: (tree nodeNamed: 'Clap')) equals: '1.2 is not vX.Y.Z'
]

{ #category : 'tests - tags' }
BslReleaseTreeTest >> testRefusalOfATagNotAfterTheLatest [

	| tree |
	tree := self clapTree.
	self assert: (tree refusalOf: 'v0.9.0' for: (tree nodeNamed: 'Clap')) equals: 'v0.9.0 is not after v1.0.0'
]

{ #category : 'tests - tags' }
BslReleaseTreeTest >> testRefusalOfAnExistingTag [

	| tree |
	tree := self clapTree.
	self assert: (tree refusalOf: 'v1.0.0' for: (tree nodeNamed: 'Clap')) equals: 'v1.0.0 already exists'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testRootInNoClone [

	| tree |
	tree := BslReleaseTree on: (self rootDeclaring: '') projectUrl: nil access: access.
	tree build.
	self assert: tree root stateText equals: 'not ready: no clone holds BaselineOfRoot'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testRootNeedsRelease [

	| document tree |
	document := self rootDeclaring: ''.
	access repository: (self urlOf: 'Root') commits: #( 'First' 'Add a command' ).
	access repository: (self urlOf: 'Root') tag: 'v1.0.0' at: 1.
	tree := self treeOn: document.
	self assert: tree root state equals: #needsRelease.
	self assert: tree root commits asArray equals: #( 'Add a command' ).
	self assert: tree root stateText equals: 'needs release: 1 commit after v1.0.0'
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testRootNotOnGitHub [

	| tree |
	tree := BslReleaseTree on: (self rootDeclaring: '') projectUrl: 'gitlab://pharo-contributions/Root' access: access.
	tree build.
	self assert: tree root state equals: #notSupported.
	self assert: tree root reason equals: 'not on GitHub: gitlab://pharo-contributions/Root'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testRootUpToDate [

	| tree |
	tree := self treeDeclaring: ''.
	self assert: tree root name equals: 'Root'.
	self assert: tree root isRoot.
	self assert: tree root state equals: #upToDate.
	self assert: tree root children isEmpty
]

{ #category : 'tests' }
BslReleaseTreeTest >> testRootWithAnUndeclaredRequirementHasNoChildren [

	| tree |
	tree := self treeOn: (self rootDeclaring: 'spec package: ''Root-UI'' with: [ spec requires: #( ''Model'' ) ].').
	self assert: tree root children isEmpty.
	self assert: tree root state equals: #hasErrors
]

{ #category : 'tests' }
BslReleaseTreeTest >> testRootWithoutVersionTag [

	| document tree |
	document := self rootDeclaring: ''.
	access repository: (self urlOf: 'Root') commits: #( 'First' ).
	tree := self treeOn: document.
	self assert: tree root state equals: #needsRelease.
	self assert: tree root stateText equals: 'needs release: no version tag yet'
]

{ #category : 'tests - selection errors' }
BslReleaseTreeTest >> testSelectingAProjectNotSelectableRaisesError [

	| tree |
	tree := self treeDeclaring: ''.
	self should: [ tree selectForRelease: tree root ] raise: Error
]

{ #category : 'tests - selection' }
BslReleaseTreeTest >> testSelectingDoesNotFetch [

	| tree fetches |
	self clapNeedingRelease.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	fetches := access fetches size.
	tree selectForRelease: (tree nodeNamed: 'Clap').
	self assert: access fetches size equals: fetches
]

{ #category : 'tests - selection' }
BslReleaseTreeTest >> testSelectingProposesThePatchTag [

	| tree |
	self clapNeedingRelease.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	tree selectForRelease: (tree nodeNamed: 'Clap').
	self assert: (tree isSelected: (tree nodeNamed: 'Clap')).
	self assert: (tree tagOf: (tree nodeNamed: 'Clap')) equals: 'v1.0.1'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testSharedDependencyIsOneNode [

	| tree commander |
	self
		project: 'Commander'
		commits: #( 'First' )
		tags: { ('v2.0.0' -> 1) }
		declaring: ''.
	self
		project: 'Clap'
		commits: #( 'First' )
		tags: { ('v1.0.0' -> 1) }
		declaring: (self pin: 'Commander' at: 'v2.0.0').
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0') , (self pin: 'Commander' at: 'v2.0.0').
	commander := tree nodeNamed: 'Commander'.
	self assert: (commander parents collect: [ :each | each name ]) asSet equals: #( 'Root' 'Clap' ) asSet.
	self assert: commander state equals: #upToDate
]

{ #category : 'tests - selection' }
BslReleaseTreeTest >> testTheSelectionStaysWhenBuildingAgain [

	| tree |
	self clapNeedingRelease.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	tree selectForRelease: (tree nodeNamed: 'Clap').
	tree tag: (tree nodeNamed: 'Clap') as: 'v1.1.0'.
	tree build.
	self assert: (tree tagOf: (tree nodeNamed: 'Clap')) equals: 'v1.1.0'
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testVersionTagNotStrict [

	self clapNeedingRelease.
	access repository: (self urlOf: 'Clap') tag: '1.1' at: 2.
	self assert: (self reasonOfClapDeclaredAs: (self pin: 'Clap' at: 'v1.0.0')) equals: 'tag 1.1 is not vX.Y.Z'
]

{ #category : 'helpers' }
BslReleaseTreeTest >> treeDeclaring: aString [

	^ self treeOn: (self rootDeclaring: aString)
]

{ #category : 'helpers' }
BslReleaseTreeTest >> treeOn: aDocument [

	^ (BslReleaseTree on: aDocument projectUrl: (self urlOf: 'Root') access: access)
		  build;
		  yourself
]

{ #category : 'helpers' }
BslReleaseTreeTest >> urlOf: aProjectName [

	^ 'github://pharo-contributions/' , aProjectName
]
