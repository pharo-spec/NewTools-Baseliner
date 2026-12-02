"
I test `BslReleaseTree` on a recorded access: the states of the root and of its dependencies, the projects not supported and why, where the dependencies are read from, shared dependencies and cycles.
"
Class {
	#name : 'BslReleaseTreeTest',
	#superclass : 'BslReleaseTestCase',
	#category : 'NewTools-Baseliner-Release-Tests',
	#package : 'NewTools-Baseliner-Release-Tests'
}

{ #category : 'helpers' }
BslReleaseTreeTest >> clapTree [
	"A tree whose Clap needs a release after v1.0.0"

	self clapNeedingRelease.
	^ self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')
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

{ #category : 'tests - one project per baseline' }
BslReleaseTreeTest >> testACopyIsTheProjectItCopies [

	| releaseTree |
	self clapNeedingRelease.
	releaseTree := self treeDeclaring:
		        (self pin: 'Clap' at: 'v1.0.0')
		        , 'spec project: ''Clap Tests'' copyFrom: ''Clap'' with: [ spec loads: #( ''Tests'' ) ].'.
	self assert: (releaseTree root children collect: [ :each | each name ] as: Array) equals: #( 'Clap' ).
	self assert: (releaseTree nodeNamed: 'Clap') state equals: #needsRelease.
	self assert: (releaseTree nodeNamed: 'Clap Tests') isNil
]

{ #category : 'tests - selection' }
BslReleaseTreeTest >> testAProjectNoLongerSelectableIsDeselected [

	self clapNeedingRelease.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	tree selectForRelease: (tree nodeNamed: 'Clap').
	access beDirty: (self urlOf: 'Clap').
	tree build.
	self deny: (tree isSelected: (tree nodeNamed: 'Clap'))
]

{ #category : 'tests - one project per baseline' }
BslReleaseTreeTest >> testAProjectWithoutClassNameLoadsTheBaselineOfItsName [
	"Metacello gives spec project: 'Clap' with: [ ... ] without className: the class BaselineOfClap"

	| releaseTree |
	self clapNeedingRelease.
	releaseTree := self treeDeclaring:
		               'spec project: ''Clap'' with: [ spec repository: ''' , (self urlOf: 'Clap') , ':v1.0.0/src'' ].'.
	self assert: (releaseTree nodeNamed: 'Clap') state equals: #needsRelease
]

{ #category : 'tests - one project per baseline' }
BslReleaseTreeTest >> testAnAliasIsNamedAfterItsBaselineClass [
	"ClapCore is a name local to the root; the project is BaselineOfClap"

	| releaseTree clap |
	self clapNeedingRelease.
	releaseTree := self treeDeclaring:
		               'spec project: ''ClapCore'' with: [ spec className: ''BaselineOfClap''; repository: ''' , (self urlOf: 'Clap')
		               , ':v1.0.0/src'' ].'.
	clap := releaseTree nodeNamed: 'Clap'.
	self assert: (releaseTree root children collect: [ :each | each name ] as: Array) equals: #( 'Clap' ).
	self assert: clap state equals: #needsRelease.
	self assert: clap baselineClassName equals: 'BaselineOfClap'.
	self assert: ((clap aliasesIn: 'Root') collect: [ :each | each key ] as: Array) equals: #( 'ClapCore' )
]

{ #category : 'tests - baselines' }
BslReleaseTreeTest >> testBaselineClassOfAProjectLoadedInTheImage [

	tree := BslReleaseTree instanceRecorded.
	self assert: (tree baselineClassOf: (BslReleaseNode named: 'Metacello')) identicalTo: BaselineOfMetacello
]

{ #category : 'tests - baselines' }
BslReleaseTreeTest >> testBaselineClassOfAProjectNotLoadedIsNil [

	tree := BslReleaseTree instanceRecorded.
	self assert: (tree baselineClassOf: tree root) isNil
]

{ #category : 'tests - baselines' }
BslReleaseTreeTest >> testBaselineDocumentOfADependencyIsReadFromItsRepository [

	tree := BslReleaseTree instanceRecorded.
	self assert: (tree baselineDocumentOf: (tree nodeNamed: 'Clap')) baselineClassName equals: 'BaselineOfClap'
]

{ #category : 'tests - baselines' }
BslReleaseTreeTest >> testBaselineDocumentOfADependencyNotFoundIsNil [

	tree := BslReleaseTree instanceRecorded.
	self assert: (tree baselineDocumentOf: (tree nodeNamed: 'Shapes')) isNil
]

{ #category : 'tests - baselines' }
BslReleaseTreeTest >> testBaselineDocumentOfADependencyWithoutRepositoryIsNil [

	tree := BslReleaseTree instanceRecorded.
	self assert: (tree baselineDocumentOf: (BslReleaseNode named: 'Unknown')) isNil
]

{ #category : 'tests - baselines' }
BslReleaseTreeTest >> testBaselineDocumentOfTheRootIsTheDocumentReleased [

	tree := BslReleaseTree instanceRecorded.
	self assert: (tree baselineDocumentOf: tree root) identicalTo: tree document
]

{ #category : 'tests' }
BslReleaseTreeTest >> testBuildAgainReadsTheRepositoriesAgain [

	self clapNeedingRelease.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	access beDirty: (self urlOf: 'Clap').
	tree build.
	self
		assert: (tree nodeNamed: 'Clap') stateText
		equals:
		'not ready: the image has changes of its packages that are not committed: a version must hold everything that is released. Commit them, then push.'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testChildrenOfAProjectAreTheProjectsOfItsBaselineInTheImage [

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
	self assert: (tree nodeNamed: 'Clap') children asArray equals: { (tree nodeNamed: 'Commander') }
]

{ #category : 'tests - selection errors' }
BslReleaseTreeTest >> testChoosingARefusedTagRaisesError [

	self clapNeedingRelease.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	tree selectForRelease: (tree nodeNamed: 'Clap').
	self should: [ tree tag: (tree nodeNamed: 'Clap') as: 'v1.0.0' ] raise: Error
]

{ #category : 'tests - tags' }
BslReleaseTreeTest >> testChoosingATag [

	tree := self clapTree.
	tree selectForRelease: (tree nodeNamed: 'Clap').
	tree tag: (tree nodeNamed: 'Clap') as: 'v1.1.0'.
	self assert: (tree tagOf: (tree nodeNamed: 'Clap')) equals: 'v1.1.0'
]

{ #category : 'tests - selection errors' }
BslReleaseTreeTest >> testChoosingATagOfAProjectNotSelectedRaisesError [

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
		equals:
		'BaselineOfRoot computes its repository instead of writing it as a string: a release replaces the repository by one with the new version, and would lose the computation. Write the repository as a literal string in BaselineOfRoot.'
]

{ #category : 'tests - one project per baseline' }
BslReleaseTreeTest >> testDeclarationsOfTheSameBaselineClassAreOneProject [

	| releaseTree |
	self clapNeedingRelease.
	releaseTree := self treeDeclaring:
		        (self pin: 'Clap' at: 'v1.0.0')
		        , 'spec project: ''ClapCore'' with: [ spec className: ''BaselineOfClap''; repository: ''' , (self urlOf: 'Clap')
		        , ':v1.0.0/src'' ].'.
	self assert: (releaseTree root children collect: [ :each | each name ] as: Array) equals: #( 'Clap' ).
	self assert: (releaseTree nodeNamed: 'Clap') state equals: #needsRelease
]

{ #category : 'tests - one project per baseline' }
BslReleaseTreeTest >> testDeclarationsOfTheSameBaselineClassPinningDifferentVersionsAreNotSupported [

	| releaseTree |
	self clapNeedingRelease.
	releaseTree := self treeDeclaring:
		        (self pin: 'Clap' at: 'v1.0.0')
		        , 'spec project: ''ClapCore'' with: [ spec className: ''BaselineOfClap''; repository: ''' , (self urlOf: 'Clap')
		        , ':v0.9.0/src'' ].'.
	self assert: (releaseTree root children collect: [ :each | each name ] as: Array) equals: #( 'Clap' ).
	self assert: (releaseTree nodeNamed: 'Clap') state equals: #notSupported
]

{ #category : 'tests - declarations' }
BslReleaseTreeTest >> testDeclaredWithBaselineIsAWarning [

	| clap |
	self clapNeedingRelease.
	clap := (self treeDeclaring:
		         'spec baseline: ''Clap'' with: [ spec repository: ''github://pharo-contributions/Clap:v1.0.0/src'' ].') nodeNamed:
		        'Clap'.
	self assert: clap state equals: #needsRelease.
	self assert: clap isSelectable.
	self assert: clap warnings size equals: 1.
	self assert: (clap stateText includesSubstring:
		 '(warning: BaselineOfRoot declares it with spec baseline: ''Clap'' with: [ ... ]; prefer spec project:')
]

{ #category : 'tests - declarations' }
BslReleaseTreeTest >> testDeclaredWithProjectIsTheMainForm [

	| clap |
	self clapNeedingRelease.
	clap := (self treeDeclaring:
		         'spec project: ''Clap'' with: [ spec className: ''BaselineOfClap''; repository: ''github://pharo-contributions/Clap:v1.0.0/src'' ].')
		        nodeNamed: 'Clap'.
	self assert: clap state equals: #needsRelease.
	self assert: clap warnings isEmpty
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testDeclaredWithSeveralRepositories [

	self clapNeedingRelease.
	self
		assert: (self reasonOfClapDeclaredAs: (self pin: 'Clap' at: 'v1.0.0') , (self pin: 'Clap' at: 'v1.1.0'))
		equals:
		'BaselineOfRoot declares it with several repositories (github://pharo-contributions/Clap:v1.0.0/src, github://pharo-contributions/Clap:v1.1.0/src): a release would not know which one to pin. Declare a single repository in BaselineOfRoot.'
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testDeclaredWithoutRepository [

	self clapNeedingRelease.
	self
		assert: (self reasonOfClapDeclaredAs: 'spec baseline: ''Clap'' with: [ spec className: ''BaselineOfClap'' ].')
		equals:
		'BaselineOfRoot declares it without a repository, so a release has no version to replace. In BaselineOfRoot, add spec repository: ''github://owner/project:vX.Y.Z/path'' to its declaration.'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testDependencyBehind [

	| clap |
	self clapNeedingRelease.
	access beBehind: (self urlOf: 'Clap').
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')) nodeNamed: 'Clap'.
	self assert: clap state equals: #behind.
	self deny: clap isSelectable.
	self
		assert: clap reason
		equals: 'its remote has commits its clone has not: a release must start from the latest commit. Pull them.'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testDependencyCycleIsReadOnce [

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

{ #category : 'tests - detached head' }
BslReleaseTreeTest >> testDependencyDetachedAtAnotherVersionIsNotReady [

	| clap |
	self
		project: 'Clap'
		commits: #( 'First' 'Fix the parser' 'Add an option' )
		tags: {
			('v1.0.0' -> 1).
			('v1.1.0' -> 3) }
		declaring: ''.
	access repository: (self urlOf: 'Clap') detachedAt: 'v1.0.0'.
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.1.0')) nodeNamed: 'Clap'.
	self assert: clap state equals: #notReady.
	self
		assert: clap reason
		equals:
		'its clone is at v1.0.0, not on a branch nor at v1.1.0, the version its parents pin: a release commits and creates versions on a branch. Check out a branch, or v1.1.0.'
]

{ #category : 'tests - detached head' }
BslReleaseTreeTest >> testDependencyDetachedAtItsPinnedVersionIsUpToDate [

	| clap |
	self clapNeedingRelease.
	access repository: (self urlOf: 'Clap') detachedAt: 'v1.0.0'.
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')) nodeNamed: 'Clap'.
	self assert: clap state equals: #upToDate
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
	self assert: clap currentTag name equals: 'v1.0.0'.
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
	self
		assert: clap reason
		equals:
		'the image has changes of its packages that are not committed: a version must hold everything that is released. Commit them, then push.'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testDependencyNotReadyWithCommitsNotPushed [

	| clap |
	self clapNeedingRelease.
	access beUnpushed: (self urlOf: 'Clap').
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')) nodeNamed: 'Clap'.
	self assert: clap state equals: #notReady.
	self
		assert: clap reason
		equals: 'its branch has commits that are not pushed: a version must point at a commit everyone can load. Push them.'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testDependencyNotReadyWithoutBranch [

	| clap |
	self clapNeedingRelease.
	access repository: (self urlOf: 'Clap') branch: nil.
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')) nodeNamed: 'Clap'.
	self assert: clap state equals: #notReady.
	self
		assert: clap reason
		equals: 'no branch is checked out in its clone: a release commits and creates versions on a branch. Check out a branch.'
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
BslReleaseTreeTest >> testDependencyWhoseBaselineIsNotLoadedIsNotSupported [

	| clap |
	self clapNeedingRelease.
	access repository: (self urlOf: 'Clap') baseline: (self baselineOf: 'Other' declaring: '').
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')) nodeNamed: 'Clap'.
	self assert: clap state equals: #notSupported.
	self
		assert: clap reason
		equals:
		'BaselineOfClap is not loaded in this image: a release works on the baselines of the image. Load it.'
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
	self assert: clap stateText equals: 'needs release: 2 commits after v1.0.0 (warning: push rights unknown)'
]

{ #category : 'tests - selection' }
BslReleaseTreeTest >> testDeselecting [

	self clapNeedingRelease.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	tree selectForRelease: (tree nodeNamed: 'Clap').
	tree deselectForRelease: (tree nodeNamed: 'Clap').
	self deny: (tree isSelected: (tree nodeNamed: 'Clap')).
	self assert: (tree tagOf: (tree nodeNamed: 'Clap')) isNil
]

{ #category : 'tests' }
BslReleaseTreeTest >> testDetailText [

	self clapNeedingRelease.
	access repository: (self urlOf: 'Clap') pushRights: #unknown.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	self assert: tree root detailText equals: 'v1.0.0'.
	self assert: (tree nodeNamed: 'Clap') detailText equals: '2 commits after v1.0.0 (warning: push rights unknown)'
]

{ #category : 'tests - declarations' }
BslReleaseTreeTest >> testErrorsAreFindingsThatPreventARelease [

	| clap |
	self clapNeedingRelease.
	clap := (self treeDeclaring: 'spec baseline: ''Clap'' with: [ spec repository: ''gitlab://pharo-contributions/Clap:v1.0.0/src'' ].') nodeNamed: 'Clap'.
	self assert: (clap errors collect: [ :each | each kind ]) asArray equals: #( #notSupported ).
	self assert: clap reason equals: clap errors first text.
	self deny: clap isSelectable
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testFollowsBranch [

	self clapNeedingRelease.
	self
		assert: (self reasonOfClapDeclaredAs: (self pin: 'Clap' at: 'master'))
		equals:
		'BaselineOfRoot pins it to master, which is not a version of github://pharo-contributions/Clap (a branch?), so Metacello loads whatever that branch holds. A release compares its commits with the pinned vX.Y.Z version, then pins the new version instead. In BaselineOfRoot, pin it to an existing vX.Y.Z version.'
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testFollowsDefaultBranch [

	self
		assert:
		(self reasonOfClapDeclaredAs: 'spec baseline: ''Clap'' with: [ spec repository: ''github://pharo-contributions/Clap/src'' ].')
		equals:
		'BaselineOfRoot does not pin it to a version: its repository, github://pharo-contributions/Clap/src, names no version, so Metacello loads its default branch. A release compares its commits with the pinned vX.Y.Z version, then pins the new version instead. In BaselineOfRoot, pin it to an existing version: github://pharo-contributions/Clap:vX.Y.Z/src.'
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

	tree := self clapTree.
	self assert: (tree refusalOf: 'v1.3.0' for: (tree nodeNamed: 'Clap')) isNil
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testNotOnGitHub [

	self
		assert: (self reasonOfClapDeclaredAs:
			 'spec baseline: ''Clap'' with: [ spec repository: ''gitlab://pharo-contributions/Clap:v1.0.0/src'' ].')
		equals:
		'its repository, gitlab://pharo-contributions/Clap:v1.0.0/src, is not on GitHub: only projects on GitHub can be released for now.'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testOnAccessFindsTheRepositoryOfTheRoot [

	tree := BslReleaseTree on: (self rootDeclaring: '') access: access.
	tree build.
	self assert: tree root projectUrl equals: (self urlOf: 'Root').
	self assert: tree root state equals: #upToDate
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testPinnedToAnotherTagForm [

	self clapNeedingRelease.
	access repository: (self urlOf: 'Clap') tag: 'release-3' at: 2.
	self
		assert: (self reasonOfClapDeclaredAs: (self pin: 'Clap' at: 'release-3'))
		equals:
		'BaselineOfRoot pins it to release-3, which is not of the form vX.Y.Z: a release numbers its new version from the pinned one. Tag that commit vX.Y.Z, and pin that version in BaselineOfRoot.'
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testPinnedToDifferentTags [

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
	self
		assert: (tree nodeNamed: 'Commander') reason
		equals:
		'BaselineOfRoot pins it to v2.0.0 and BaselineOfClap to v1.0.0: a release would not know which version to start from. Pin the same version in both baselines.'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testPreReleaseAboveTheLatestIsNotIgnored [

	| clap |
	self clapNeedingRelease.
	access repository: (self urlOf: 'Clap') tag: 'v1.1.0-rc1' at: 2.
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')) nodeNamed: 'Clap'.
	self assert: clap state equals: #notSupported
]

{ #category : 'tests - tags' }
BslReleaseTreeTest >> testProposedTags [

	tree := self clapTree.
	self assert: (tree proposedTagsOf: (tree nodeNamed: 'Clap')) asArray equals: #( 'v1.0.1' 'v1.1.0' 'v2.0.0' )
]

{ #category : 'tests - tags' }
BslReleaseTreeTest >> testProposedTagsWithoutVersionTag [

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

	tree := self clapTree.
	self assert: (tree refusalOf: '1.2' for: (tree nodeNamed: 'Clap')) equals: '1.2 is not vX.Y.Z'
]

{ #category : 'tests - tags' }
BslReleaseTreeTest >> testRefusalOfATagNotAfterTheLatest [

	tree := self clapTree.
	self assert: (tree refusalOf: 'v0.9.0' for: (tree nodeNamed: 'Clap')) equals: 'v0.9.0 is not after v1.0.0'
]

{ #category : 'tests - tags' }
BslReleaseTreeTest >> testRefusalOfAnExistingTag [

	tree := self clapTree.
	self assert: (tree refusalOf: 'v1.0.0' for: (tree nodeNamed: 'Clap')) equals: 'v1.0.0 already exists'
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testRepositoryNotUnderstood [

	self
		assert: (self reasonOfClapDeclaredAs: 'spec baseline: ''Clap'' with: [ spec repository: ''Clap'' ].')
		equals:
		'its repository, Clap, is not of the form type://owner/project:version/path: a release can neither read its version nor replace it. Write it in that form.'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testRootInNoClone [

	tree := BslReleaseTree on: (self rootDeclaring: '') projectUrl: nil access: access.
	tree build.
	self
		assert: tree root stateText
		equals:
		'not ready: no Iceberg repository of this image holds BaselineOfRoot: a release needs the clone of its repository to fetch, commit, create versions and push. Clone its repository in Iceberg, or add the clone you have.'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testRootNeedsRelease [

	| document |
	document := self rootDeclaring: ''.
	access repository: (self urlOf: 'Root') commits: #( 'First' 'Add a command' ).
	access repository: (self urlOf: 'Root') tag: 'v1.0.0' at: 1.
	tree := self treeOn: document.
	self assert: tree root state equals: #needsRelease.
	self assert: tree root commits asArray equals: #( 'Add a command' ).
	self assert: tree root stateText equals: 'needs release: 1 commit after v1.0.0'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testRootNotCloned [

	| root |
	root := self rootDeclaring: ''.
	access beNotCloned: (self urlOf: 'Root').
	tree := BslReleaseTree on: root projectUrl: (self urlOf: 'Root') access: access.
	tree build.
	self
		assert: tree root stateText
		equals:
		'not ready: no clone of github://pharo-contributions/Root in Iceberg: a release needs it to fetch, commit, create versions and push. Clone it in Iceberg.'
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testRootNotOnGitHub [

	tree := BslReleaseTree on: (self rootDeclaring: '') projectUrl: 'gitlab://pharo-contributions/Root' access: access.
	tree build.
	self assert: tree root state equals: #notSupported.
	self
		assert: tree root reason
		equals: 'its repository, gitlab://pharo-contributions/Root, is not on GitHub: only projects on GitHub can be released for now.'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testRootUpToDate [

	tree := self treeDeclaring: ''.
	self assert: tree root name equals: 'Root'.
	self assert: tree root isRoot.
	self assert: tree root state equals: #upToDate.
	self assert: tree root children isEmpty
]

{ #category : 'tests' }
BslReleaseTreeTest >> testRootWithAnUndeclaredRequirementHasNoChildren [

	tree := self treeOn: (self rootDeclaring: 'spec package: ''Root-UI'' with: [ spec requires: #( ''Model'' ) ].').
	self assert: tree root children isEmpty.
	self assert: tree root state equals: #hasErrors
]

{ #category : 'tests - not supported' }
BslReleaseTreeTest >> testRootWithoutStrictVersionTag [

	| root |
	self
		project: 'Root'
		commits: #( 'First' 'Second' )
		tags: { ('3.5.0' -> 1) }
		declaring: ''.
	root := BslBaselineDocument onTonelString: (self baselineOf: 'Root' declaring: '').
	tree := BslReleaseTree on: root projectUrl: (self urlOf: 'Root') access: access.
	tree build.
	self assert: tree root state equals: #notSupported.
	self
		assert: tree root reason
		equals:
		'its repository has the tag 3.5.0, which looks like a version, but no vX.Y.Z version: a release numbers the new version from the current vX.Y.Z version, and would ignore 3.5.0. Rename its versions as vX.Y.Z.'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testRootWithoutVersionTag [

	| document |
	document := self rootDeclaring: ''.
	access repository: (self urlOf: 'Root') commits: #( 'First' ).
	tree := self treeOn: document.
	self assert: tree root state equals: #needsRelease.
	self assert: tree root stateText equals: 'needs release: no version yet'
]

{ #category : 'tests - selection errors' }
BslReleaseTreeTest >> testSelectingAProjectNotSelectableRaisesError [

	tree := self treeDeclaring: ''.
	self should: [ tree selectForRelease: tree root ] raise: Error
]

{ #category : 'tests - selection' }
BslReleaseTreeTest >> testSelectingDoesNotFetch [

	| fetches |
	self clapNeedingRelease.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	fetches := access fetches size.
	tree selectForRelease: (tree nodeNamed: 'Clap').
	self assert: access fetches size equals: fetches
]

{ #category : 'tests - selection' }
BslReleaseTreeTest >> testSelectingProposesThePatchTag [

	self clapNeedingRelease.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	tree selectForRelease: (tree nodeNamed: 'Clap').
	self assert: (tree isSelected: (tree nodeNamed: 'Clap')).
	self assert: (tree tagOf: (tree nodeNamed: 'Clap')) equals: 'v1.0.1'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testSharedDependencyIsOneNode [

	| commander |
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

{ #category : 'tests - detached head' }
BslReleaseTreeTest >> testTheCurrentVersionIsTheOneCheckedOutNotTheHighest [

	| clap |
	self
		project: 'Clap'
		commits: #( 'First' 'Fix the parser' 'Add an option' )
		tags: {
			('v1.0.0' -> 1).
			('v1.1.0' -> 3) }
		declaring: ''.
	access repository: (self urlOf: 'Clap') detachedAt: 'v1.0.0'.
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')) nodeNamed: 'Clap'.
	self assert: clap currentTag name equals: 'v1.0.0'.
	self assert: clap commits isEmpty
]

{ #category : 'tests - one project per baseline' }
BslReleaseTreeTest >> testTheSameBaselineUnderAliasesOfTwoParentsIsOneProject [

	| releaseTree commander |
	self commanderNeedingRelease.
	self
		project: 'Clap'
		commits: #( 'First' )
		tags: { ('v1.0.0' -> 1) }
		declaring: 'spec project: ''Cmd'' with: [ spec className: ''BaselineOfCommander''; repository: ''' , (self urlOf: 'Commander')
			, ':v2.0.0/src'' ].'.
	releaseTree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0') , (self pin: 'Commander' at: 'v2.0.0').
	commander := releaseTree nodeNamed: 'Commander'.
	self assert: (releaseTree nodes select: [ :each | each baselineClassName = 'BaselineOfCommander' ]) size equals: 1.
	self assert: (commander parents collect: [ :each | each name ] as: Set) equals: #( 'Root' 'Clap' ) asSet.
	self assert: ((commander aliasesIn: 'Clap') collect: [ :each | each key ] as: Array) equals: #( 'Cmd' ).
	self assert: ((commander aliasesIn: 'Root') collect: [ :each | each key ] as: Array) equals: #( 'Commander' )
]

{ #category : 'tests - selection' }
BslReleaseTreeTest >> testTheSelectionStaysWhenBuildingAgain [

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
	self
		assert: (self reasonOfClapDeclaredAs: (self pin: 'Clap' at: 'v1.0.0'))
		equals:
		'its repository has the tag 1.1, which reads as a version above its current vX.Y.Z version, v1.0.0, but is not of the form vX.Y.Z: a release numbers the new version from v1.0.0, and would ignore 1.1. Rename 1.1 as vX.Y.Z, or delete it.'
]

{ #category : 'tests' }
BslReleaseTreeTest >> testVersionTagsNotStrictBelowTheCurrentAreIgnored [

	| clap |
	self clapNeedingRelease.
	access repository: (self urlOf: 'Clap') tag: 'v0.10' at: 1.
	access repository: (self urlOf: 'Clap') tag: 'v1.0.0-alpha' at: 1.
	access repository: (self urlOf: 'Clap') tag: 'beta01' at: 1.
	clap := (self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')) nodeNamed: 'Clap'.
	self assert: clap state equals: #needsRelease.
	self assert: clap currentTag name equals: 'v1.0.0'
]

{ #category : 'tests - declarations' }
BslReleaseTreeTest >> testWarningsAreFindingsThatDoNotPreventARelease [

	| clap |
	self clapNeedingRelease.
	clap := (self treeDeclaring: 'spec baseline: ''Clap'' with: [ spec repository: ''github://pharo-contributions/Clap:v1.0.0/src'' ].') nodeNamed: 'Clap'.
	self assert: (clap warnings collect: [ :each | each kind ]) asArray equals: #( #baselineDeclaration ).
	self assert: (clap warnings allSatisfy: [ :each | each class = BslFinding and: [ each subject = 'Clap' ] ]).
	self assert: clap errors isEmpty.
	self assert: clap isSelectable
]
