"
I test `BslEmptyGroupCheck` alone: for each problem, a small baseline that triggers it and a close one that does not.

"
Class {
	#name : 'BslEmptyGroupCheckTest',
	#superclass : 'BslCheckTestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'helpers' }
BslEmptyGroupCheckTest >> checks [

	^ { BslEmptyGroupCheck new }
]

{ #category : 'tests' }
BslEmptyGroupCheckTest >> testAGroupWithMembersIsFine [

	self assert: (self findingsOfKind: #emptyGroup inBaseline: 'spec package: ''A''. spec group: ''G'' with: #( ''A'' )') isEmpty
]

{ #category : 'tests' }
BslEmptyGroupCheckTest >> testAnEmptyGroupIsAWarning [

	| findings |
	findings := self findingsOfKind: #emptyGroup inBaseline: 'spec package: ''A''. spec group: ''G'' with: #(  )'.
	self assert: findings size equals: 1.
	self assert: findings first isWarning.
	self assert: findings first subject equals: 'G'.
	self assert: findings first text equals: 'The group ''G'' includes nothing'
]

{ #category : 'tests - fixes' }
BslEmptyGroupCheckTest >> testAnEmptyGroupOffersToRemoveIt [

	| finding |
	finding := (self findingsOfKind: #emptyGroup inBaseline: 'spec package: ''UI''. spec group: ''Tests'' with: #(  )') first.
	self assert: (self fixesOf: finding) equals: #( 'Remove the group ''Tests'' and its uses' )
]

{ #category : 'tests - class comment' }
BslEmptyGroupCheckTest >> testTheExampleOfTheClassComment [

	self assert: (self demoTextsOf: BslEmptyGroupCheck) equals: #( 'The group ''Tests'' includes nothing' )
]
