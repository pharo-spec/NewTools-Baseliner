"
I test `BslObsoleteMetacelloApiCheck` alone: for each problem, a small baseline that triggers it and a close one that does not.

"
Class {
	#name : 'BslObsoleteMetacelloApiCheckTest',
	#superclass : 'BslCheckTestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'helpers' }
BslObsoleteMetacelloApiCheckTest >> checks [

	^ { BslObsoleteMetacelloApiCheck new }
]

{ #category : 'tests' }
BslObsoleteMetacelloApiCheckTest >> testACurrentBaselineIsFine [

	self assert: (self findingsOfKind: #obsoleteMetacelloAPI in: (BslBaselineDocument onTonelString: self fixtureTonel)) isEmpty
]

{ #category : 'tests' }
BslObsoleteMetacelloApiCheckTest >> testAnObsoleteMessageIsAWarning [

	| document findings |
	document := self documentWithBaseline: 'spec author: ''me''. spec package: ''A'''.
	findings := self findingsOfKind: #obsoleteMetacelloAPI in: document.
	self assert: findings size equals: 1.
	self assert: findings first isWarning.
	self assert: findings first subject equals: 'author:'.
	self assert: findings first text equals: '#author: does nothing in a baseline any more: remove it'.
	self assert: (findings first location textIn: document) equals: 'author: ''me'''
]

{ #category : 'tests - fixes' }
BslObsoleteMetacelloApiCheckTest >> testAnObsoleteMessageOffersToRemoveIt [

	| finding |
	finding := (self findingsOfKind: #obsoleteMetacelloAPI inBaseline: 'spec author: ''me''. spec package: ''UI''') first.
	self assert: (self fixesOf: finding) equals: #( 'Remove the obsolete message author:' )
]

{ #category : 'tests' }
BslObsoleteMetacelloApiCheckTest >> testObsoleteMessagesInAHelperAreFound [

	| document |
	document := self documentWithMethods: {
		            (self baselineMethodWith: 'self versionIn: spec').
		            'versionIn: spec
	spec versionString: ''1.0''; blessing: #release' }.
	self
		assert: ((self findingsOfKind: #obsoleteMetacelloAPI in: document) collect: [ :each | each subject ] as: Array)
		equals: #( 'versionString:' 'blessing:' )
]

{ #category : 'tests - class comment' }
BslObsoleteMetacelloApiCheckTest >> testTheExampleOfTheClassComment [

	self
		assert: (self demoTextsOf: BslObsoleteMetacelloApiCheck)
		equals: #( '#blessing: does nothing in a baseline any more: remove it' )
]

{ #category : 'tests' }
BslObsoleteMetacelloApiCheckTest >> testTheRemovedPackageRepositoryURLIsAWarning [

	| document |
	document := self documentWithMethods: {
		            (self baselineMethodWith: 'spec package: ''A''').
		            'whereFrom
	^ self packageRepositoryURL' }.
	self
		assert: (self textsOf: (self findingsOfKind: #obsoleteMetacelloAPI in: document))
		equals: #( '#packageRepositoryURL was removed from Metacello: send packageRepositoryURLForSpec: instead' )
]

{ #category : 'tests' }
BslObsoleteMetacelloApiCheckTest >> testTheSameMessageToAnotherReceiverIsFine [

	self assert:
		(self findingsOfKind: #obsoleteMetacelloAPI inBaseline: 'spec package: ''A'' with: [ self class description: ''x'' ]') isEmpty
]
