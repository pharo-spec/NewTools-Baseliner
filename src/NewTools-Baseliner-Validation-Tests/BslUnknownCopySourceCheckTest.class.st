"
I test `BslUnknownCopySourceCheck` alone: for each problem, a small baseline that triggers it and a close one that does not.

"
Class {
	#name : 'BslUnknownCopySourceCheckTest',
	#superclass : 'BslCheckTestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'helpers' }
BslUnknownCopySourceCheckTest >> checks [

	^ { BslUnknownCopySourceCheck new }
]

{ #category : 'tests' }
BslUnknownCopySourceCheckTest >> testCopyingADeclaredProjectIsFine [

	self assert: (self
		 findingsOfKind: #unknownCopySource
		 inBaseline: 'spec baseline: ''P'' with: [ spec repository: ''github://o/p:v1.0.0/src'' ].
		spec project: ''R'' copyFrom: ''P'' with: [ spec loads: #( ''Tests'' ) ]') isEmpty
]

{ #category : 'tests' }
BslUnknownCopySourceCheckTest >> testCopyingAPackageIsAnError [

	self
		assert: (self textsOf: (self findingsOfKind: #unknownCopySource inBaseline: 'spec package: ''P''.
		spec project: ''R'' copyFrom: ''P'' with: [ spec loads: #( ''Tests'' ) ]'))
		equals: #( '''R'' copies ''P'', which is not declared as a project before it' )
]

{ #category : 'tests' }
BslUnknownCopySourceCheckTest >> testCopyingAProjectDeclaredAfterIsAnError [

	self
		assert:
			(self
				 findingsOfKind: #unknownCopySource
				 inBaseline: 'spec project: ''R'' copyFrom: ''P'' with: [ spec loads: #( ''Tests'' ) ].
		spec baseline: ''P'' with: [ spec repository: ''github://o/p:v1.0.0/src'' ]') size
		equals: 1
]

{ #category : 'tests' }
BslUnknownCopySourceCheckTest >> testCopyingAProjectDeclaredWithAComputedNameIsFine [
	"The source finds no literal declaration of 'P', but Metacello reads the baseline: 'P' is declared"

	| document |
	document := self documentWithMethods: {
		            (self baselineMethodWith: 'self declare: ''P'' in: spec.
		spec project: ''R'' copyFrom: ''P'' with: [ spec loads: #( ''Tests'' ) ]').
		            'declare: aName in: spec
	spec baseline: aName with: [ spec repository: ''github://o/p:v1.0.0/src'' ]' }.
	self assert: (self findingsOfKind: #unknownCopySource in: document) isEmpty
]

{ #category : 'tests' }
BslUnknownCopySourceCheckTest >> testCopyingAnUndeclaredProjectIsAnError [

	| findings |
	findings := self
		            findingsOfKind: #unknownCopySource
		            inBaseline: 'spec project: ''R'' copyFrom: ''Nope'' with: [ spec loads: #( ''Tests'' ) ]'.
	self assert: findings size equals: 1.
	self assert: findings first isError.
	self assert: findings first subject equals: 'R'.
	self assert: findings first text equals: '''R'' copies ''Nope'', which is not declared as a project before it'
]

{ #category : 'tests' }
BslUnknownCopySourceCheckTest >> testTheBaselineCannotBeReadEither [
	"Metacello stops reading the baseline at the copy: the validator says so too"

	self
		assert: (self
			 findingsOfKind: #unreadableBaseline
			 inBaseline: 'spec project: ''R'' copyFrom: ''Nope'' with: [ spec loads: #( ''Tests'' ) ]') size
		equals: 1
]

{ #category : 'tests - class comment' }
BslUnknownCopySourceCheckTest >> testTheExampleOfTheClassComment [

	self
		assert: (self demoTextsOf: BslUnknownCopySourceCheck)
		equals: #( 'The baseline cannot be read: Source spec named ''Clap'' not found'
			   '''ClapTests'' copies ''Clap'', which is not declared as a project before it' )
]
