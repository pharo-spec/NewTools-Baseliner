"
I test `BslRequirementCycleCheck` alone: for each problem, a small baseline that triggers it and a close one that does not.

"
Class {
	#name : 'BslRequirementCycleCheckTest',
	#superclass : 'BslCheckTestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'helpers' }
BslRequirementCycleCheckTest >> checks [

	^ { BslRequirementCycleCheck new }
]

{ #category : 'tests' }
BslRequirementCycleCheckTest >> testACycleIsReportedOnce [

	self
		assert:
			(self textsOf: (self findingsOfKind: #requirementCycle inBaseline: 'spec package: ''B'' with: [ spec requires: #( ''C'' ) ].
		spec package: ''C'' with: [ spec requires: #( ''A'' ) ].
		spec package: ''A'' with: [ spec requires: #( ''B'' ) ]'))
		equals: #( 'Requirement cycle: A -> B -> C -> A' )
]

{ #category : 'tests' }
BslRequirementCycleCheckTest >> testACycleThroughAGroup [

	self
		assert:
			(self textsOf: (self findingsOfKind: #requirementCycle inBaseline: 'spec package: ''A'' with: [ spec requires: #( ''G'' ) ].
		spec group: ''G'' with: #( ''A'' )'))
		equals: #( 'Requirement cycle: A -> G -> A' )
]

{ #category : 'tests' }
BslRequirementCycleCheckTest >> testADiamondIsNotACycle [

	self assert: (self findingsOfKind: #requirementCycle inBaseline: 'spec package: ''A''.
		spec package: ''B'' with: [ spec requires: #( ''A'' ) ].
		spec package: ''C'' with: [ spec requires: #( ''A'' ) ].
		spec package: ''D'' with: [ spec requires: #( ''B'' ''C'' ) ].
		spec group: ''default'' with: #( ''D'' )') isEmpty
]

{ #category : 'tests' }
BslRequirementCycleCheckTest >> testAPackageRequiringItself [

	self
		assert:
		(self textsOf: (self findingsOfKind: #requirementCycle inBaseline: 'spec package: ''A'' with: [ spec requires: #( ''A'' ) ]'))
		equals: #( 'Requirement cycle: A -> A' )
]

{ #category : 'tests' }
BslRequirementCycleCheckTest >> testGroupsIncludingEachOther [

	self
		assert: (self textsOf: (self findingsOfKind: #requirementCycle inBaseline: 'spec group: ''G'' with: #( ''H'' ).
		spec group: ''H'' with: #( ''G'' )'))
		equals: #( 'Requirement cycle: G -> H -> G' )
]

{ #category : 'tests - class comment' }
BslRequirementCycleCheckTest >> testTheExampleOfTheClassComment [

	self assert: (self demoTextsOf: BslRequirementCycleCheck) equals: #( 'Requirement cycle: Core -> UI -> Core' )
]

{ #category : 'tests' }
BslRequirementCycleCheckTest >> testTwoPackagesRequiringEachOtherIsAnError [

	| findings |
	findings := self findingsOfKind: #requirementCycle inBaseline: 'spec package: ''A'' with: [ spec requires: #( ''B'' ) ].
		spec package: ''B'' with: [ spec requires: #( ''A'' ) ]'.
	self assert: findings size equals: 1.
	self assert: findings first isError.
	self assert: findings first subject equals: 'A'.
	self assert: findings first text equals: 'Requirement cycle: A -> B -> A'
]
