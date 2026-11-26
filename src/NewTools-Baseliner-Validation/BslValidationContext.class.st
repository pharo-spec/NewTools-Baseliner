"
I am what a check needs to look at a baseline under one profile: the `BslBaselineDocument`, the `BslProfile`, the version spec the baseline builds under it (nil when it cannot be read), and the report the findings go to.

`BslValidator>>validate` creates one of me per profile and passes me to each check (`BslCheck>>check:`).

## Examples

```
BslValidationContext instanceCurrent
```

## Design Rationale

- Checks add their findings through me rather than to the report: I set the profile of each finding, and point it at the declaration of its subject when the check gave no location. Checks stay short and do not repeat this.
- `loadableSpecs` answers the specs as declared, not in load order: computing the load order fails on cycles and undeclared names, which are exactly what some checks report.

## Usage

An instance lives for one profile of one validation.

"
Class {
	#name : 'BslValidationContext',
	#superclass : 'Object',
	#instVars : [
		'document',
		'profile',
		'version',
		'report',
		'code'
	],
	#category : 'NewTools-Baseliner-Validation-Validator',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Validator'
}

{ #category : 'instance creation' }
BslValidationContext class >> document: aDocument profile: aProfile version: aVersionSpecOrNil report: aReport [

	^ self new
		  setDocument: aDocument
		  profile: aProfile
		  version: aVersionSpecOrNil
		  report: aReport;
		  yourself
]

{ #category : 'instances' }
BslValidationContext class >> instanceCurrent [

	<sampleInstance>
	| document |
	document := BslBaselineDocument instanceWithProblems.
	^ self
		  document: document
		  profile: BslProfile current
		  version: document currentVersion
		  report: BslValidationReport new
]

{ #category : 'reporting' }
BslValidationContext >> add: aFinding [
	"Report aFinding under my profile. Without a location of its own, it points at the declaration of its subject"

	aFinding location ifNil: [ aFinding location: (self locationOf: aFinding subject) ].
	aFinding addProfile: profile.
	report add: aFinding
]

{ #category : 'reporting' }
BslValidationContext >> addAll: aCollectionOfFindings [

	aCollectionOfFindings do: [ :each | self add: each ]
]

{ #category : 'accessing' }
BslValidationContext >> code [
	"The BslCodeDependencies of the packages of the baseline, or nil when the validation does not look at the code (level 1)"

	^ code
]

{ #category : 'accessing' }
BslValidationContext >> code: aCodeDependencies [

	code := aCodeDependencies
]

{ #category : 'accessing' }
BslValidationContext >> declarations [
	"The declarations the constructor runs under my profile"

	^ document declarationsIn: profile
]

{ #category : 'accessing' }
BslValidationContext >> document [

	^ document
]

{ #category : 'accessing' }
BslValidationContext >> loadableSpecs [
	"The packages, groups and project references of my version, as declared: not ordered, since ordering fails on the very problems the checks report"

	^ version packagesSpec loadableSpecs
]

{ #category : 'reporting' }
BslValidationContext >> locationOf: aString [
	"The location of the first declaration of aString under my profile, or nil"

	^ (document declarationsNamed: aString in: profile) ifEmpty: [ nil ] ifNotEmpty: [ :declarations | declarations first location ]
]

{ #category : 'accessing' }
BslValidationContext >> profile [

	^ profile
]

{ #category : 'accessing' }
BslValidationContext >> report [

	^ report
]

{ #category : 'accessing' }
BslValidationContext >> setDocument: aDocument profile: aProfile version: aVersionSpecOrNil report: aReport [

	document := aDocument.
	profile := aProfile.
	version := aVersionSpecOrNil.
	report := aReport
]

{ #category : 'accessing' }
BslValidationContext >> version [
	"The version spec the baseline builds under my profile, or nil when it cannot be read"

	^ version
]
