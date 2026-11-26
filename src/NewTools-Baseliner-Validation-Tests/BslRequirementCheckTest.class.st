"
I test `BslRequirementCheck` alone, on fixture packages: for each problem, a small baseline and code that trigger it and close ones that do not.

"
Class {
	#name : 'BslRequirementCheckTest',
	#superclass : 'BslCodeTestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'helpers' }
BslRequirementCheckTest >> checks [

	^ { BslRequirementCheck new }
]

{ #category : 'helpers' }
BslRequirementCheckTest >> defineUiUsingCore [
	"UI uses Core: UiB inherits from CoreA"

	self defineClass: #CoreA in: 'Core'.
	self defineClass: #ModelA in: 'Model'.
	self defineClass: #UiB superclass: #CoreA in: 'UI'
]

{ #category : 'tests - fixes' }
BslRequirementCheckTest >> testAMissingRequirementOffersToAddIt [

	| finding |
	self defineUiUsingCore.
	finding := (self findingsOfKind: #missingRequirement inBaseline: 'spec package: ''Core''. spec package: ''UI''') first.
	self assert: (self fixesOf: finding) equals: #( 'Make ''UI'' require ''Core''' )
]

{ #category : 'tests' }
BslRequirementCheckTest >> testLevel1DoesNotLookAtTheCode [

	self defineUiUsingCore.
	self assert:
		((BslValidator on: (self documentWithBaseline: 'spec package: ''Core''. spec package: ''UI''')) validate findingsOfKind:
			 #missingRequirement) isEmpty
]

{ #category : 'tests' }
BslRequirementCheckTest >> testRequiringAGroupIncludingThePackageIsFine [

	self defineUiUsingCore.
	self assert: (self reportOf: (self documentWithBaseline: 'spec package: ''Core''.
		spec group: ''Base'' with: #( ''Core'' ).
		spec package: ''UI'' with: [ spec requires: #( ''Base'' ) ]')) isEmpty
]

{ #category : 'tests' }
BslRequirementCheckTest >> testRequiringAPackageIsFine [

	self defineUiUsingCore.
	self assert:
		(self reportOf:
			 (self documentWithBaseline: 'spec package: ''Core''. spec package: ''UI'' with: [ spec requires: #( ''Core'' ) ]')) isEmpty
]

{ #category : 'tests' }
BslRequirementCheckTest >> testRequiringAPackageOnlyThroughAnotherIsAWarning [

	| findings |
	self defineUiUsingCore.
	findings := self findingsOfKind: #indirectRequirement inBaseline: 'spec package: ''Core''.
		spec package: ''Model'' with: [ spec requires: #( ''Core'' ) ].
		spec package: ''UI'' with: [ spec requires: #( ''Model'' ) ]'.
	self assert: findings size equals: 1.
	self assert: findings first isWarning.
	self
		assert: findings first text
		equals: '''UI'' uses ''Core'' (UiB inherits from CoreA) but requires it only through ''Model'': require it directly'
]

{ #category : 'tests - class comment' }
BslRequirementCheckTest >> testTheExampleOfTheClassComment [

	self assert: (self demoKindsAndSubjectsOf: BslRequirementCheck) equals: {
		(#indirectRequirement -> 'NewTools-Baseliner-Validation-Tests').
		(#missingRequirement -> 'NewTools-Baseliner-Validation-Tests') }
]

{ #category : 'tests' }
BslRequirementCheckTest >> testTheReasonsAreCounted [

	self defineUiUsingCore.
	self compile: 'core ^ CoreA new' in: #UiB.
	self
		assert: (self textsOf: (self findingsOfKind: #missingRequirement inBaseline: 'spec package: ''Core''. spec package: ''UI'''))
		equals: #( '''UI'' uses ''Core'' (UiB inherits from CoreA, and 1 more) but does not require it' )
]

{ #category : 'tests' }
BslRequirementCheckTest >> testUsingAPackageTheBaselineDoesNotDeclareIsNotChecked [
	"Core is not a package of this baseline: it comes from elsewhere"

	self defineUiUsingCore.
	self assert: (self reportOf: (self documentWithBaseline: 'spec package: ''UI''')) isEmpty
]

{ #category : 'tests' }
BslRequirementCheckTest >> testUsingAPackageWithoutRequiringItIsAnError [

	| findings |
	self defineUiUsingCore.
	findings := self findingsOfKind: #missingRequirement inBaseline: 'spec package: ''Core''. spec package: ''UI'''.
	self assert: findings size equals: 1.
	self assert: findings first isError.
	self assert: findings first subject equals: 'UI'.
	self assert: findings first text equals: '''UI'' uses ''Core'' (UiB inherits from CoreA) but does not require it'
]
