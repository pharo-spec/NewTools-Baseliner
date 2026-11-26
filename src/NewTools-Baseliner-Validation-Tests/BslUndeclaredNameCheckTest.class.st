"
I test `BslUndeclaredNameCheck` alone: for each problem, a small baseline that triggers it and a close one that does not.

"
Class {
	#name : 'BslUndeclaredNameCheckTest',
	#superclass : 'BslCheckTestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'helpers' }
BslUndeclaredNameCheckTest >> checks [

	^ { BslUndeclaredNameCheck new }
]

{ #category : 'tests' }
BslUndeclaredNameCheckTest >> testAGroupIncludingAnUndeclaredNameIsAnError [

	self
		assert: (self textsOf:
			 (self findingsOfKind: #undeclaredName inBaseline: 'spec package: ''A''. spec group: ''G'' with: #( ''A'' ''Nope'' )'))
		equals: #( '''G'' includes ''Nope'', which the baseline does not declare' )
]

{ #category : 'tests' }
BslUndeclaredNameCheckTest >> testAPackageOfAnotherPlatformIsUndeclaredHere [
	"B requires A, which only the GemStone block declares: an error under the current profile only"

	| findings |
	findings := self findingsOfKind: #undeclaredName inBaseline: 'spec package: ''B'' with: [ spec requires: #( ''A'' ) ].
		spec for: #gemstone do: [ spec package: ''A'' ]'.
	self assert: findings size equals: 1.
	self assert: findings first profiles asArray equals: { BslProfile current }
]

{ #category : 'tests - fixes' }
BslUndeclaredNameCheckTest >> testAnUndeclaredGroupMemberOffersToDeclareOrDropIt [

	| finding |
	finding := (self
		            findingsOfKind: #undeclaredName
		            inBaseline: 'spec package: ''UI''. spec group: ''default'' with: #( ''UI'' ''Model'' )') first.
	self assert: (self fixesOf: finding) equals: #( 'Add the package ''Model''' 'Remove ''Model'' from the group ''default''' )
]

{ #category : 'tests - fixes' }
BslUndeclaredNameCheckTest >> testAnUndeclaredRequirementOffersToDeclareOrDropIt [

	| finding |
	finding := (self findingsOfKind: #undeclaredName inBaseline: 'spec package: ''UI'' with: [ spec requires: #( ''Model'' ) ]')
		           first.
	self assert: (self fixesOf: finding) equals: #( 'Add the package ''Model''' 'Remove the requirement of ''UI'' on ''Model''' )
]

{ #category : 'tests - fixes' }
BslUndeclaredNameCheckTest >> testApplyingAFixSolvesTheProblem [

	| document finding |
	document := self documentWithBaseline: 'spec package: ''UI'' with: [ spec requires: #( ''Model'' ) ]'.
	finding := (self findingsOfKind: #undeclaredName in: document) first.
	document apply: finding fixes first.
	self assert: (self findingsOfKind: #undeclaredName in: document) isEmpty
]

{ #category : 'tests' }
BslUndeclaredNameCheckTest >> testRequiringAnUndeclaredNameIsAnError [

	| findings |
	findings := self findingsOfKind: #undeclaredName inBaseline: 'spec package: ''A'' with: [ spec requires: #( ''Nope'' ) ]'.
	self assert: findings size equals: 1.
	self assert: findings first isError.
	self assert: findings first subject equals: 'A'.
	self assert: findings first text equals: '''A'' requires ''Nope'', which the baseline does not declare'
]

{ #category : 'tests' }
BslUndeclaredNameCheckTest >> testRequiringDeclaredNamesIsFine [

	self assert:
		(self findingsOfKind: #undeclaredName inBaseline: 'spec baseline: ''P'' with: [ spec repository: ''github://o/p:v1.0.0/src'' ].
		spec package: ''A''.
		spec package: ''B'' with: [ spec requires: #( ''A'' ''P'' ) ].
		spec group: ''G'' with: #( ''A'' ''B'' ).
		spec group: ''default'' with: #( ''G'' )') isEmpty
]

{ #category : 'tests - class comment' }
BslUndeclaredNameCheckTest >> testTheExampleOfTheClassComment [

	self
		assert: (self demoTextsOf: BslUndeclaredNameCheck)
		equals: #( '''UI'' requires ''Model'', which the baseline does not declare'
			   '''default'' includes ''Tests'', which the baseline does not declare' )
]

{ #category : 'tests' }
BslUndeclaredNameCheckTest >> testTheFindingPointsAtTheRequiringDeclaration [

	| document finding |
	document := self documentWithBaseline: 'spec package: ''A'' with: [ spec requires: #( ''Nope'' ) ]'.
	finding := (self findingsOfKind: #undeclaredName in: document) first.
	self assert: ((finding location textIn: document) beginsWith: 'package: ''A'' with:')
]
