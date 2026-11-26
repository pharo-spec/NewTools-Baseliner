"
I test `BslUnusedRequirementCheck` alone, on fixture packages: for each problem, a small baseline and code that trigger it and close ones that do not.

"
Class {
	#name : 'BslUnusedRequirementCheckTest',
	#superclass : 'BslCodeTestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'helpers' }
BslUnusedRequirementCheckTest >> checks [

	^ { BslUnusedRequirementCheck new }
]

{ #category : 'tests' }
BslUnusedRequirementCheckTest >> testARequirementNeverUsedIsAnInfo [

	| findings |
	self defineClass: #CoreA in: 'Core'.
	self defineClass: #UiB in: 'UI'.
	findings := self
		            findingsOfKind: #unusedRequirement
		            inBaseline: 'spec package: ''Core''. spec package: ''UI'' with: [ spec requires: #( ''Core'' ) ]'.
	self assert: findings size equals: 1.
	self assert: findings first isInfo.
	self assert: findings first subject equals: 'UI'.
	self assert: findings first text equals: '''UI'' requires ''Core'' but its code does not use it'
]

{ #category : 'tests' }
BslUnusedRequirementCheckTest >> testARequirementWithoutCodeIsNotChecked [
	"The missing package is the problem there, see BslMissingPackageCheck"

	self defineClass: #UiB in: 'UI'.
	self assert:
		(self reportOf:
			 (self documentWithBaseline: 'spec package: ''Core''. spec package: ''UI'' with: [ spec requires: #( ''Core'' ) ]')) isEmpty
]

{ #category : 'tests' }
BslUnusedRequirementCheckTest >> testAUsedRequirementIsFine [

	self defineClass: #CoreA in: 'Core'.
	self defineClass: #UiB superclass: #CoreA in: 'UI'.
	self assert:
		(self reportOf:
			 (self documentWithBaseline: 'spec package: ''Core''. spec package: ''UI'' with: [ spec requires: #( ''Core'' ) ]')) isEmpty
]

{ #category : 'tests - fixes' }
BslUnusedRequirementCheckTest >> testAnUnusedRequirementOffersToRemoveIt [

	| finding |
	self defineClass: #CoreA in: 'Core'.
	self defineClass: #UiB in: 'UI'.
	finding := (self
		            findingsOfKind: #unusedRequirement
		            inBaseline: 'spec package: ''Core''. spec package: ''UI'' with: [ spec requires: #( ''Core'' ) ]') first.
	self assert: (self fixesOf: finding) equals: #( 'Remove the requirement of ''UI'' on ''Core''' )
]

{ #category : 'tests' }
BslUnusedRequirementCheckTest >> testRequiringAGroupOrAProjectIsNotChecked [
	"Requiring a group or a project is a way to load it first, its packages are not all meant to be used"

	self defineClass: #CoreA in: 'Core'.
	self defineClass: #UiB in: 'UI'.
	self assert:
		(self reportOf: (self documentWithBaseline: 'spec baseline: ''P'' with: [ spec repository: ''github://o/p:v1.0.0/src'' ].
		spec package: ''Core''.
		spec group: ''Base'' with: #( ''Core'' ).
		spec package: ''UI'' with: [ spec requires: #( ''Base'' ''P'' ) ]')) isEmpty
]

{ #category : 'tests - class comment' }
BslUnusedRequirementCheckTest >> testTheExampleOfTheClassComment [

	self
		assert: (self demoTextsOf: BslUnusedRequirementCheck)
		equals: #( '''NewTools-Baseliner-Core-Tests'' requires ''NewTools-Baseliner-Validation'' but its code does not use it' )
]
