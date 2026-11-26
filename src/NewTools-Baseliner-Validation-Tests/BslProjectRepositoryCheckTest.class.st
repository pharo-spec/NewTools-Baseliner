"
I test `BslProjectRepositoryCheck` alone: for each problem, a small baseline that triggers it and a close one that does not.

"
Class {
	#name : 'BslProjectRepositoryCheckTest',
	#superclass : 'BslCheckTestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'helpers' }
BslProjectRepositoryCheckTest >> checks [

	^ { BslProjectRepositoryCheck new }
]

{ #category : 'tests' }
BslProjectRepositoryCheckTest >> findingsForRepository: aString [

	^ (self reportOf: (self documentWithBaseline: ('spec baseline: ''P'' with: [ spec repository: ''{1}'' ]' format: { aString })))
		  findings
]

{ #category : 'tests' }
BslProjectRepositoryCheckTest >> testACommitIsPinned [

	self assert: (self findingsForRepository: 'github://o/p:9f8e7d6/src') isEmpty
]

{ #category : 'tests' }
BslProjectRepositoryCheckTest >> testAProjectOnABranchIsAWarning [

	| findings |
	findings := self findingsForRepository: 'github://o/p:master/src'.
	self assert: (findings collect: [ :each | each kind ] as: Array) equals: #( #unpinnedProject ).
	self assert: findings first isWarning.
	self
		assert: findings first text
		equals:
		'The project ''P'' follows the branch ''master'' of github://o/p:master/src: pin a version, for example a tag such as v1.2.0'
]

{ #category : 'tests' }
BslProjectRepositoryCheckTest >> testAProjectWithoutRepositoryIsAWarning [

	| findings |
	findings := self findingsOfKind: #projectWithoutRepository inBaseline: 'spec baseline: ''P'' with: [ spec loads: #( ''Core'' ) ]'.
	self assert: findings size equals: 1.
	self assert: findings first isWarning.
	self assert: findings first subject equals: 'P'.
	self
		assert: findings first text
		equals: 'The project ''P'' has no repository: Metacello loads it only if it is already registered in the image'
]

{ #category : 'tests' }
BslProjectRepositoryCheckTest >> testAProjectWithoutVersionIsAWarning [

	self
		assert: (self textsOf: (self findingsForRepository: 'github://o/p/src'))
		equals:
		#( 'The project ''P'' is loaded from github://o/p/src, which names no version: pin one, for example a tag such as v1.2.0' )
]

{ #category : 'tests' }
BslProjectRepositoryCheckTest >> testARangeOfVersionsIsAWarning [

	| findings |
	findings := self findingsForRepository: 'github://o/p:v1.x.x/src'.
	self assert: (findings collect: [ :each | each kind ] as: Array) equals: #( #unpinnedProject ).
	self assert: findings first isWarning.
	self
		assert: findings first text
		equals:
		'The project ''P'' follows the versions v1.x.x of github://o/p:v1.x.x/src: each load can take a newer one; pin a version, for example a tag such as v1.2.0'
]

{ #category : 'tests' }
BslProjectRepositoryCheckTest >> testARepositoryThatIsNotGitIsNotChecked [

	self assert: (self findingsForRepository: 'http://smalltalkhub.com/mc/o/p/main') isEmpty
]

{ #category : 'tests' }
BslProjectRepositoryCheckTest >> testAShortRangeOfVersionsIsAWarning [

	self
		assert: (self textsOf: (self findingsForRepository: 'github://o/p:v1.x/src'))
		equals:
		#( 'The project ''P'' follows the versions v1.x of github://o/p:v1.x/src: each load can take a newer one; pin a version, for example a tag such as v1.2.0' )
]

{ #category : 'tests' }
BslProjectRepositoryCheckTest >> testAStarRangeOfVersionsIsAWarning [

	self assert: (self findingsForRepository: 'github://o/p:v1.*/src') size equals: 1
]

{ #category : 'tests' }
BslProjectRepositoryCheckTest >> testATagIsPinned [

	self assert: (self findingsForRepository: 'github://o/p:v1.2.0/src') isEmpty
]

{ #category : 'tests' }
BslProjectRepositoryCheckTest >> testATagOfAnotherHostIsPinned [

	self assert: (self findingsForRepository: 'gitlab://o/p:v2.0.0/src') isEmpty
]

{ #category : 'tests' }
BslProjectRepositoryCheckTest >> testATagWithASuffixIsPinned [

	self assert: (self findingsForRepository: 'github://o/p:v1.2.0-beta.1/src') isEmpty
]

{ #category : 'tests - class comment' }
BslProjectRepositoryCheckTest >> testTheExampleOfTheClassComment [

	self
		assert: (self demoTextsOf: BslProjectRepositoryCheck)
		equals:
			#( 'The project ''Bloc'' follows the branch ''master'' of github://pharo-graphics/Bloc:master/src: pin a version, for example a tag such as v1.2.0'
			   'The project ''Toplo'' follows the versions v1.x.x of github://pharo-graphics/Toplo:v1.x.x/src: each load can take a newer one; pin a version, for example a tag such as v1.2.0'
			   'The project ''Clap'' is loaded from github://pharo-contributions/clap-st/src, which names no version: pin one, for example a tag such as v1.2.0'
			   'The project ''Roassal'' has no repository: Metacello loads it only if it is already registered in the image' )
]
