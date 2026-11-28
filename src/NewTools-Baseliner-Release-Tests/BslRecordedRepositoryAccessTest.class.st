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

{ #category : 'running' }
BslRecordedRepositoryAccessTest >> clap [

	^ 'github://pharo-contributions/Clap'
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

{ #category : 'tests' }
BslRecordedRepositoryAccessTest >> testStatesByDefault [

	self assert: (access isCloned: self clap).
	self deny: (access hasUncommittedChanges: self clap).
	self deny: (access hasUnpushedCommits: self clap).
	self deny: (access isBehind: self clap)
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
