"
I test `BslMissingDoItCheck` alone: for each problem, a small baseline that triggers it and a close one that does not.

"
Class {
	#name : 'BslMissingDoItCheckTest',
	#superclass : 'BslCheckTestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'helpers' }
BslMissingDoItCheckTest >> checks [

	^ { BslMissingDoItCheck new }
]

{ #category : 'tests' }
BslMissingDoItCheckTest >> testADoItInheritedFromBaselineOfIsFine [

	self assert: (self findingsOfKind: #missingDoIt inBaseline: 'spec package: ''A'' with: [ spec postLoadDoIt: #yourself ]') isEmpty
]

{ #category : 'tests' }
BslMissingDoItCheckTest >> testADoItTheBaselineImplementsIsFine [

	| document |
	document := self documentWithMethods: {
		            (self baselineMethodWith: 'spec package: ''A'' with: [ spec postLoadDoIt: #afterLoad ]').
		            'afterLoad
	^ self' }.
	self assert: (self findingsOfKind: #missingDoIt in: document) isEmpty
]

{ #category : 'tests' }
BslMissingDoItCheckTest >> testAMissingDoItOfAPackageIsAnError [

	| findings |
	findings := self findingsOfKind: #missingDoIt inBaseline: 'spec package: ''A'' with: [ spec postLoadDoIt: #afterLoad ]'.
	self assert: findings size equals: 1.
	self assert: findings first isError.
	self assert: findings first subject equals: 'A'.
	self assert: findings first text equals: 'The post load doit #afterLoad of ''A'' is not a method of the baseline'
]

{ #category : 'tests' }
BslMissingDoItCheckTest >> testAMissingDoItOfAPackageOffersToRemoveIt [

	| findings |
	findings := self findingsOfKind: #missingDoIt inBaseline: 'spec package: ''A'' with: [ spec postLoadDoIt: #afterLoad ]'.
	self
		assert: (findings first fixes collect: [ :each | each description ] as: Array)
		equals: #( 'Remove the post load doit #afterLoad of ''A''' )
]

{ #category : 'tests' }
BslMissingDoItCheckTest >> testAMissingDoItOfAProjectIsAnError [

	self
		assert: (self textsOf: (self
			  findingsOfKind: #missingDoIt
			  inBaseline: 'spec baseline: ''P'' with: [ spec repository: ''github://o/p:v1.0.0/src''; preLoadDoIt: #beforeP ]'))
		equals: #( 'The pre load doit #beforeP of ''P'' is not a method of the baseline' )
]

{ #category : 'tests' }
BslMissingDoItCheckTest >> testAMissingDoItOfTheBaselineIsAnError [

	| document findings |
	document := self documentWithBaseline: 'spec preLoadDoIt: #beforeAll. spec package: ''A'''.
	findings := self findingsOfKind: #missingDoIt in: document.
	self
		assert: (self textsOf: findings)
		equals: #( 'The pre load doit #beforeAll of ''BaselineOfProbe'' is not a method of the baseline' )
]

{ #category : 'tests' }
BslMissingDoItCheckTest >> testAMissingDoItOfTheBaselineOffersToRemoveIt [

	| findings |
	findings := self findingsOfKind: #missingDoIt inBaseline: 'spec preLoadDoIt: #beforeAll. spec package: ''A'''.
	self
		assert: (findings first fixes collect: [ :each | each description ] as: Array)
		equals: #( 'Remove the pre load doit #beforeAll of ''BaselineOfProbe''' )
]

{ #category : 'tests - class comment' }
BslMissingDoItCheckTest >> testTheExampleOfTheClassComment [

	self
		assert: (self demoTextsOf: BslMissingDoItCheck)
		equals: #( 'The post load doit #registerTools of ''UI'' is not a method of the baseline' )
]

{ #category : 'tests' }
BslMissingDoItCheckTest >> testTheRemovalOfAMissingDoItApplies [

	| document findings |
	document := self documentWithBaseline: 'spec package: ''A'' with: [ spec postLoadDoIt: #afterLoad ]'.
	findings := self findingsOfKind: #missingDoIt in: document.
	document apply: findings first fixes first.
	self assert: (self findingsOfKind: #missingDoIt in: document) isEmpty
]
