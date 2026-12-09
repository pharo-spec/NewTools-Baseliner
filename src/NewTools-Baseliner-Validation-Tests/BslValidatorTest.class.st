"
I test `BslValidator` with all its checks: the merging of profiles, the baselines Metacello cannot read, and a clean baseline giving no finding.

"
Class {
	#name : 'BslValidatorTest',
	#superclass : 'BslCheckTestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'tests' }
BslValidatorTest >> testACleanBaselineHasNoFinding [

	self assert: (self reportOf: (BslBaselineDocument onTonelString: self fixtureTonel)) isEmpty
]

{ #category : 'tests' }
BslValidatorTest >> testAFindingMarkedAsWrongForAnotherBaselineIsKept [

	| document finding |
	document := BslBaselineDocument onCommonDeclarations: 'spec group: ''G'' with: #()'.
	finding := (BslValidator on: document) validate findings first.
	[
		BslWrongFindings mark: finding of: 'BaselineOfSomethingElse'.
		self assert: (BslValidator on: document) validate findings size equals: 1 ] ensure: [
		BslWrongFindings unmark: finding of: 'BaselineOfSomethingElse' ]
]

{ #category : 'tests' }
BslValidatorTest >> testAFindingMarkedAsWrongIsLeftOut [

	| document finding |
	document := BslBaselineDocument onCommonDeclarations: 'spec group: ''G'' with: #()'.
	finding := (BslValidator on: document) validate findings first.
	[
		BslWrongFindings mark: finding of: document baselineClassName.
		self assert: (BslValidator on: document) validate isEmpty ] ensure: [
		BslWrongFindings unmark: finding of: document baselineClassName ].
	self assert: (BslValidator on: document) validate findings size equals: 1
]

{ #category : 'tests' }
BslValidatorTest >> testAProblemOfEveryProfileIsReportedOnceWithAllProfiles [

	| document findings |
	document := self documentWithBaseline: 'spec package: ''A'' with: [ spec requires: #( ''Nope'' ) ].
		spec for: #gemstone do: [ spec package: ''B'' ]'.
	findings := self findingsOfKind: #undeclaredName in: document.
	self assert: findings size equals: 1.
	self assert: findings first profiles asArray equals: document profiles asArray
]

{ #category : 'tests' }
BslValidatorTest >> testAnUnreadableBaselineIsAnError [

	| findings |
	findings := self findingsOfKind: #unreadableBaseline inBaseline: 'spec package: ''X''. spec group: ''X'' with: #( ''A'' )'.
	self assert: findings size equals: 1.
	self assert: findings first isError.
	self assert: findings first subject equals: 'BaselineOfProbe'.
	self assert: (findings first text beginsWith: 'The baseline cannot be read: ')
]

{ #category : 'tests' }
BslValidatorTest >> testDefaultChecksLeaveOutUnusedPackagesOnDisk [

	self assert: ((BslValidator on: nil) checks noneSatisfy: [ :each | each isKindOf: BslUnusedPackageOnDiskCheck ]).
	self assert: (BslCheck allChecks anySatisfy: [ :each | each isKindOf: BslUnusedPackageOnDiskCheck ])
]

{ #category : 'tests' }
BslValidatorTest >> testFindingsOfSeveralChecks [

	| report |
	report := self reportOf: (self documentWithBaseline: 'spec author: ''me''.
		spec package: ''A'' with: [ spec requires: #( ''Nope'' ) ].
		spec group: ''G'' with: #(  )').
	self
		assert: (report findings collect: [ :each | each kind ] as: Set)
		equals: #( #obsoleteMetacelloAPI #undeclaredName #emptyGroup ) asSet.
	self assert: report hasErrors
]

{ #category : 'tests' }
BslValidatorTest >> testTheSourceIsCheckedWhenTheBaselineCannotBeRead [
	"The read fails on the conflict, the conflict is still reported"

	self
		assert:
		(self findingsOfKind: #conflictingDeclaration inBaseline: 'spec package: ''X''. spec group: ''X'' with: #( ''A'' )') size
		equals: 1
]

{ #category : 'tests' }
BslValidatorTest >> testTheVersionIsNotCheckedWhenTheBaselineCannotBeRead [

	self assert:
		(self
			 findingsOfKind: #emptyGroup
			 inBaseline: 'spec package: ''X''. spec group: ''X'' with: #(  ). spec group: ''G'' with: #(  )') isEmpty
]
