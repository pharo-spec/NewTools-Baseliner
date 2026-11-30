"
I check `BslRepositoryPathCheck`: which repositories name a folder that they should not, and its fix.
"
Class {
	#name : 'BslRepositoryPathCheckTest',
	#superclass : 'BslCheckTestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'helpers' }
BslRepositoryPathCheckTest >> checks [

	^ { BslRepositoryPathCheck new }
]

{ #category : 'helpers' }
BslRepositoryPathCheckTest >> findingsForRepository: aString [

	^ (self reportOf: (self documentWithBaseline: ('spec baseline: ''P'' with: [ spec repository: ''{1}'' ]' format: { aString })))
		  findings
]

{ #category : 'tests' }
BslRepositoryPathCheckTest >> testACopyIsReportedOnceWithTheProjectItCopies [

	| findings |
	findings := self
		            findingsOfKind: #repositoryPath
		            inBaseline: 'spec baseline: ''P'' with: [ spec repository: ''github://o/p:v1.0.0/src'' ].
		spec project: ''P Tests'' copyFrom: ''P'' with: [ spec loads: #( ''Tests'' ) ]'.
	self assert: (findings collect: [ :each | each subject ] as: Array) equals: #( 'P' )
]

{ #category : 'tests' }
BslRepositoryPathCheckTest >> testAFolderOfSeveralLevelsIsNamed [

	self assert:
		((self findingsForRepository: 'github://o/p:v1.0.0/src/main') first text includesSubstring:
			 'names its source folder ''src/main''')
]

{ #category : 'tests' }
BslRepositoryPathCheckTest >> testAGitHubRepositoryWithAFolderIsAWarning [

	| findings |
	findings := self findingsForRepository: 'github://o/p:v1.0.0/src'.
	self assert: (findings collect: [ :each | each kind -> each subject ] as: Array) equals: { (#repositoryPath -> 'P') }.
	self assert: findings first isWarning.
	self
		assert: findings first text
		equals:
		'The repository github://o/p:v1.0.0/src of ''P'' names its source folder ''src'': GitHub and GitLab repositories should not, the folder is read from the repository itself'
]

{ #category : 'tests' }
BslRepositoryPathCheckTest >> testAGitHubRepositoryWithoutFolderIsFine [

	self assert: (self findingsForRepository: 'github://o/p:v1.0.0') isEmpty
]

{ #category : 'tests' }
BslRepositoryPathCheckTest >> testAGitLabRepositoryWithAFolderIsAWarning [

	self assert: (self findingsForRepository: 'gitlab://gitlab.inria.fr:RMOD/Ghost:v1.0/repository') size equals: 1
]

{ #category : 'tests' }
BslRepositoryPathCheckTest >> testAGitLabRepositoryWithAHostAndWithoutFolderIsFine [

	self assert: (self findingsForRepository: 'gitlab://gitlab.inria.fr:RMOD/Ghost:v1.0') isEmpty
]

{ #category : 'tests' }
BslRepositoryPathCheckTest >> testApplyingTheFixLeavesNoFinding [

	| document |
	document := self documentWithBaseline: 'spec baseline: ''P'' with: [ spec repository: ''github://o/p:v1.0.0/src'' ]'.
	document apply: (self findingsOfKind: #repositoryPath in: document) first fixes first.
	self assert: (self findingsOfKind: #repositoryPath in: document) isEmpty.
	self assert: ((document sourceOf: #baseline:) includesSubstring: '''github://o/p:v1.0.0''')
]

{ #category : 'tests' }
BslRepositoryPathCheckTest >> testOtherRepositoriesNameTheirFolder [

	self assert: (self findingsForRepository: 'bitbucket://o/p:v1.0.0/src') isEmpty.
	self assert: (self findingsForRepository: 'filetree:///home/me/p/src') isEmpty
]

{ #category : 'tests' }
BslRepositoryPathCheckTest >> testTheExampleOfTheClassComment [

	self assert: (self demoKindsAndSubjectsOf: BslRepositoryPathCheck) equals: {
		(#repositoryPath -> 'Bloc').
		(#repositoryPath -> 'Ghost') }
]

{ #category : 'tests' }
BslRepositoryPathCheckTest >> testTheFixRemovesTheFolder [

	self
		assert: (self fixesOf: (self findingsForRepository: 'github://o/p:v1.0.0/src') first)
		equals: #( 'Remove the source folder ''src'' from the repository of ''P''' )
]
