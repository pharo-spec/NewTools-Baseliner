"
I test `BslValidationReport` and the severities of `BslFinding`, in particular that the same problem found under several profiles is one finding.

"
Class {
	#name : 'BslValidationReportTest',
	#superclass : 'TestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'helpers' }
BslValidationReportTest >> info [

	^ (BslFinding infoKind: #unusedRequirement subject: 'A' text: 'unused')
		  addProfile: BslProfile current;
		  yourself
]

{ #category : 'tests' }
BslValidationReportTest >> testFindingsOfKind [

	| report |
	report := BslValidationReport new.
	report
		add: (self undeclaredIn: BslProfile current);
		add: self warning.
	self assert: ((report findingsOfKind: #emptyGroup) collect: [ :each | each subject ] as: Array) equals: #( 'G' )
]

{ #category : 'tests' }
BslValidationReportTest >> testFixesAreEmptyByDefault [

	self assert: self warning fixes isEmpty
]

{ #category : 'tests' }
BslValidationReportTest >> testHasErrors [

	| report |
	report := BslValidationReport new.
	report add: (self undeclaredIn: BslProfile current).
	self assert: report hasErrors
]

{ #category : 'tests' }
BslValidationReportTest >> testIsEmpty [

	self assert: BslValidationReport new isEmpty
]

{ #category : 'tests' }
BslValidationReportTest >> testProblemsAtTwoLocationsAreTwoFindings [

	| report other |
	other := (self undeclaredIn: BslProfile current)
		         location: (BslSourceLocation selector: #baseline: interval: (30 to: 40));
		         yourself.
	report := BslValidationReport new.
	report
		add: (self undeclaredIn: BslProfile current);
		add: other.
	self assert: report findings size equals: 2
]

{ #category : 'tests' }
BslValidationReportTest >> testSeverities [

	| report |
	report := BslValidationReport new.
	report
		add: (self undeclaredIn: BslProfile current);
		add: self warning;
		add: self info.
	self assert: (report errors collect: [ :each | each kind ] as: Array) equals: #( #undeclaredName ).
	self assert: (report warnings collect: [ :each | each kind ] as: Array) equals: #( #emptyGroup ).
	self assert: (report infos collect: [ :each | each kind ] as: Array) equals: #( #unusedRequirement )
]

{ #category : 'tests' }
BslValidationReportTest >> testSeverityPredicates [

	self assert: (self undeclaredIn: BslProfile current) isError.
	self assert: self warning isWarning.
	self assert: self info isInfo.
	self deny: self warning isError
]

{ #category : 'tests' }
BslValidationReportTest >> testTheSameProblemUnderTwoProfilesIsOneFinding [

	| report |
	report := BslValidationReport new.
	report
		add: (self undeclaredIn: BslProfile current);
		add: (self undeclaredIn: (BslProfile platform: #gemstone)).
	self assert: report findings size equals: 1.
	self assert: report findings first profiles asArray equals: {
		BslProfile current.
		(BslProfile platform: #gemstone) }
]

{ #category : 'tests' }
BslValidationReportTest >> testWarningsAreNotErrors [

	| report |
	report := BslValidationReport new.
	report
		add: self warning;
		add: self info.
	self deny: report hasErrors
]

{ #category : 'helpers' }
BslValidationReportTest >> undeclaredIn: aProfile [

	^ (BslFinding errorKind: #undeclaredName subject: 'A' text: '''A'' requires ''B''')
		  location: (BslSourceLocation selector: #baseline: interval: (10 to: 20));
		  addProfile: aProfile;
		  yourself
]

{ #category : 'helpers' }
BslValidationReportTest >> warning [

	^ (BslFinding warningKind: #emptyGroup subject: 'G' text: 'empty')
		  addProfile: BslProfile current;
		  yourself
]
