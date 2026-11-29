"
I test `BslRecordedRepositoryAccess`: the facts it answers, its defaults, and what it records.
"
Class {
	#name : 'BslRecordedRepositoryAccessTest',
	#superclass : 'TestCase',
	#instVars : [
		'access'
	],
	#category : 'NewTools-Baseliner-Release-Tests',
	#package : 'NewTools-Baseliner-Release-Tests'
}

{ #category : 'helpers' }
BslRecordedRepositoryAccessTest >> baselineSourceIn: definitions [
	"The source of the baseline: method among the Monticello definitions of a baseline"

	^ (definitions detect: [ :each | each isMethodDefinition and: [ each selector = #baseline: ] ]) source
]

{ #category : 'running' }
BslRecordedRepositoryAccessTest >> clap [

	^ 'github://pharo-contributions/Clap'
]

{ #category : 'helpers' }
BslRecordedRepositoryAccessTest >> clapBaselineDeclaring: aString [

	^ BslBaselineDocument tonelNamed: 'BaselineOfClap' withMethods: { (BslBaselineDocument baselineMethodDeclaring: aString) }
]

{ #category : 'helpers' }
BslRecordedRepositoryAccessTest >> packagesOf: definitions [

	^ (BslBaselineDocument onDefinitions: definitions origin: BslOrigin new) currentVersion packages
		  collect: [ :each | each name ]
		  as: Array
]

{ #category : 'running' }
BslRecordedRepositoryAccessTest >> setUp [

	super setUp.
	access := BslRecordedRepositoryAccess new.
	access repository: self clap commits: #( 'First' 'Add the parser' 'Fix the parser' 'Add an option' ).
	access repository: self clap tag: 'v1.0.0' at: 1.
	access repository: self clap tag: 'v1.1.0' at: 2.
	access repository: self clap tag: 'release-3' at: 3
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testBaselineAtTag [

	access repository: self clap baseline: (self clapBaselineDeclaring: 'spec package: ''Clap-Core''') at: 'v1.0.0'.
	access repository: self clap baseline: (self clapBaselineDeclaring: 'spec package: ''Clap-Commands''').
	self assert: (self packagesOf: (access baselineNamed: 'Clap' of: self clap at: 'v1.0.0')) equals: #( 'Clap-Core' )
]

{ #category : 'tests - errors' }
BslRecordedRepositoryAccessTest >> testBaselineAtUnknownTagRaisesNotFound [

	self should: [ access baselineNamed: 'Clap' of: self clap at: 'v9.0.0' ] raise: NotFound
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testBaselineCheckedOut [

	access repository: self clap baseline: (self clapBaselineDeclaring: 'spec package: ''Clap-Core''') at: 'v1.0.0'.
	access repository: self clap baseline: (self clapBaselineDeclaring: 'spec package: ''Clap-Commands''').
	self assert: (self packagesOf: (access baselineNamed: 'Clap' of: self clap)) equals: #( 'Clap-Commands' )
]

{ #category : 'tests - writing' }
BslRecordedRepositoryAccessTest >> testBaselineDocumentIsSavedAtTheHead [

	| document |
	access repository: self clap baseline: (self clapBaselineDeclaring:
		 'spec baseline: ''Commander'' with: [ spec repository: ''github://pharo-contributions/Commander:v2.0.0/src'' ]').
	document := access baselineDocumentNamed: 'Clap' of: self clap.
	document apply: (BslSetProjectRepository project: 'Commander' repository: 'github://pharo-contributions/Commander:v2.0.1/src').
	document save.
	self assert: ((self baselineSourceIn: (access baselineNamed: 'Clap' of: self clap)) includesSubstring: 'Commander:v2.0.1').
	self assert: access actions asArray equals: #( 'save BaselineOfClap of Clap' )
]

{ #category : 'tests - writing' }
BslRecordedRepositoryAccessTest >> testBaselineDocumentOfAProjectWithoutBaselineIsNil [

	self assert: (access baselineDocumentNamed: 'Clap' of: self clap) isNil
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testBaselineNotRecordedIsNil [

	self assert: (access baselineNamed: 'Clap' of: self clap at: 'v1.0.0') isNil
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testBaselineOfAnotherNameIsNil [

	access repository: self clap baseline: (self clapBaselineDeclaring: 'spec package: ''Clap-Core''').
	self assert: (access baselineNamed: 'Commander' of: self clap) isNil
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testBranchOf [

	self assert: (access branchOf: self clap) equals: 'master'
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testBranchOfDetachedHead [

	access repository: self clap branch: nil.
	self assert: (access branchOf: self clap) isNil
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testClone [

	access beNotCloned: self clap.
	self deny: (access isCloned: self clap).
	access clone: self clap.
	self assert: (access isCloned: self clap).
	self assert: access clones asArray equals: { self clap }
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testCloneOfClonedClonesNothing [

	access clone: self clap.
	self assert: access clones isEmpty
]

{ #category : 'tests - writing' }
BslRecordedRepositoryAccessTest >> testCommitAddsACommitNotPushed [

	access commit: self clap baselineNamed: 'Clap' message: 'Pin Commander to v2.0.1'.
	self assert: (access commitsOf: self clap since: 'v1.1.0') first equals: 'Pin Commander to v2.0.1'.
	self assert: (access hasUnpushedCommits: self clap).
	self assert: access actions asArray equals: #( 'commit Clap "Pin Commander to v2.0.1"' )
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testCommitsSince [

	self assert: (access commitsOf: self clap since: 'v1.1.0') asArray equals: #( 'Add an option' 'Fix the parser' )
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testCommitsSinceTagOfHead [

	access repository: self clap tag: 'v2.0.0' at: 4.
	self assert: (access commitsOf: self clap since: 'v2.0.0') isEmpty
]

{ #category : 'tests - errors' }
BslRecordedRepositoryAccessTest >> testCommitsSinceUnknownTagRaisesNotFound [

	self should: [ access commitsOf: self clap since: 'v9.0.0' ] raise: NotFound
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testFetchIsRecorded [

	self assert: access fetches isEmpty.
	access fetch: self clap.
	self assert: access fetches asArray equals: { self clap }
]

{ #category : 'tests - errors' }
BslRecordedRepositoryAccessTest >> testFetchOfNotClonedRaisesNotFound [

	access beNotCloned: self clap.
	self should: [ access fetch: self clap ] raise: NotFound
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testHasUncommittedChanges [

	access beDirty: self clap.
	self assert: (access hasUncommittedChanges: self clap).
	self deny: (access hasUnpushedCommits: self clap)
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testHasUnpushedCommits [

	access beUnpushed: self clap.
	self assert: (access hasUnpushedCommits: self clap).
	self deny: (access isBehind: self clap)
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testIsBehind [

	access beBehind: self clap.
	self assert: (access isBehind: self clap).
	self deny: (access hasUncommittedChanges: self clap)
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testLatestVersionTagOf [

	self assert: (access latestVersionTagOf: self clap) name equals: 'v1.1.0'
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testLatestVersionTagOfWithoutVersionTags [

	access repository: 'github://pharo/Empty' commits: #( 'First' ).
	self assert: (access latestVersionTagOf: 'github://pharo/Empty') isNil
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testProjectUrlOfBaseline [

	access repository: self clap baseline: (self clapBaselineDeclaring: 'spec package: ''Clap-Core''').
	self assert: (access projectUrlOfBaseline: 'BaselineOfClap') equals: self clap
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testProjectUrlOfBaselineNotRecordedIsNil [

	access repository: self clap baseline: (self clapBaselineDeclaring: 'spec package: ''Clap-Core''').
	self assert: (access projectUrlOfBaseline: 'BaselineOfCommander') isNil
]

{ #category : 'tests - writing' }
BslRecordedRepositoryAccessTest >> testPushPushesTheCommits [

	access commit: self clap baselineNamed: 'Clap' message: 'Pin Commander to v2.0.1'.
	access push: self clap.
	self deny: (access hasUnpushedCommits: self clap).
	self assert: access actions last equals: 'push Clap'
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testPushRights [

	access repository: self clap pushRights: #denied.
	self assert: (access pushRightsOf: self clap) equals: #denied
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testPushRightsByDefault [

	self assert: (access pushRightsOf: self clap) equals: #granted
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testPushRightsOfNotCloned [

	access beNotCloned: self clap.
	self assert: (access pushRightsOf: self clap) equals: #granted
]

{ #category : 'tests - writing' }
BslRecordedRepositoryAccessTest >> testPushTag [

	access tag: self clap as: 'v1.2.0'.
	access pushTag: 'v1.2.0' of: self clap.
	self assert: access actions last equals: 'push the tag v1.2.0 of Clap'
]

{ #category : 'tests - tags' }
BslRecordedRepositoryAccessTest >> testRecentTagNamesAreAtMostTheCountAsked [

	self assert: (access recentTagNamesOf: self clap count: 2) equals: #( 'release-3' 'v1.1.0' )
]

{ #category : 'tests - tags' }
BslRecordedRepositoryAccessTest >> testRecentTagNamesAreTheNewestFirst [

	access repository: self clap tag: 'v1.2.0' at: 4.
	self assert: (access recentTagNamesOf: self clap count: 5) equals: #( 'v1.2.0' 'release-3' 'v1.1.0' 'v1.0.0' )
]

{ #category : 'tests - tags' }
BslRecordedRepositoryAccessTest >> testRecentTagNamesOfACommitPutItsVersionTagsFirst [

	access repository: self clap tag: 'v1.1.x' at: 3.
	access repository: self clap tag: 'v1.2.0' at: 3.
	self assert: (access recentTagNamesOf: self clap count: 3) equals: #( 'v1.2.0' 'v1.1.x' 'release-3' )
]

{ #category : 'tests - errors' }
BslRecordedRepositoryAccessTest >> testRecentTagNamesOfNotClonedRaisesNotFound [

	self should: [ access recentTagNamesOf: 'github://pharo-contributions/Unknown' count: 5 ] raise: NotFound
]

{ #category : 'tests - writing errors' }
BslRecordedRepositoryAccessTest >> testRecordedFailureRaisesError [

	access repository: self clap failOn: #push.
	self should: [ access push: self clap ] raise: Error
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testStatesByDefault [

	self assert: (access isCloned: self clap).
	self deny: (access hasUncommittedChanges: self clap).
	self deny: (access hasUnpushedCommits: self clap).
	self deny: (access isBehind: self clap)
]

{ #category : 'tests - writing' }
BslRecordedRepositoryAccessTest >> testTagTagsTheHead [

	access tag: self clap as: 'v1.2.0'.
	self assert: (access latestVersionTagOf: self clap) name equals: 'v1.2.0'.
	self assert: (access commitsOf: self clap since: 'v1.2.0') isEmpty.
	self assert: access actions asArray equals: #( 'tag Clap v1.2.0' )
]

{ #category : 'tests - writing errors' }
BslRecordedRepositoryAccessTest >> testTagThatExistsRaisesError [

	self should: [ access tag: self clap as: 'v1.1.0' ] raise: Error
]

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testTagsOf [

	self assert: ((access tagsOf: self clap) collect: [ :each | each name ] as: Set) equals: #( 'v1.0.0' 'v1.1.0' 'release-3' ) asSet
]

{ #category : 'tests - errors' }
BslRecordedRepositoryAccessTest >> testTagsOfNotClonedRaisesNotFound [

	access beNotCloned: self clap.
	self should: [ access tagsOf: self clap ] raise: NotFound
]

{ #category : 'tests - errors' }
BslRecordedRepositoryAccessTest >> testUnknownRepositoryRaisesNotFound [

	self should: [ access tagsOf: 'github://pharo/Unknown' ] raise: NotFound
]
