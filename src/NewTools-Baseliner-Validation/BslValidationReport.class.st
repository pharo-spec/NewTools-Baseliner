"
I am the result of validating a baseline: the findings, in the order they were found, each with the profiles it was found under.

`BslValidator>>validate` creates and fills me. My users read `findings`, `errors`, `warnings`, `infos`, `findingsOfKind:` and `findingsAbout:`.

## Examples

```
BslValidator exampleWithProblems
```

## Design Rationale

- `add:` merges a finding into one already there when they report the same problem at the same place (`BslFinding>>isSameProblemAs:`), adding only its profiles: a baseline checked under five profiles does not show the same problem five times.
- I follow the shape of `MetacelloResolution` (`errors`, `warnings`) so that MVS reports and mine read alike.

## Usage

Filled once by the validator, then only read. Validating again makes a new report.

"
Class {
	#name : 'BslValidationReport',
	#superclass : 'Object',
	#instVars : [
		'findings'
	],
	#category : 'NewTools-Baseliner-Validation-Findings',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Findings'
}

{ #category : 'instances' }
BslValidationReport class >> instanceWithOneError [

	<sampleInstance>
	^ self new
		  add: BslFinding instanceUndeclaredName;
		  yourself
]

{ #category : 'adding' }
BslValidationReport >> add: aFinding [
	"Add aFinding, or only its profiles when the same problem was already found under another profile"

	findings
		detect: [ :each | each isSameProblemAs: aFinding ]
		ifFound: [ :each | aFinding profiles do: [ :profile | each addProfile: profile ] ]
		ifNone: [ findings add: aFinding ].
	^ aFinding
]

{ #category : 'accessing' }
BslValidationReport >> errors [

	^ findings select: [ :each | each isError ]
]

{ #category : 'accessing' }
BslValidationReport >> findings [
	"In the order they were found"

	^ findings asArray
]

{ #category : 'accessing' }
BslValidationReport >> findingsAbout: aString [

	^ findings select: [ :each | each subject = aString ]
]

{ #category : 'accessing' }
BslValidationReport >> findingsOfKind: aSymbol [

	^ findings select: [ :each | each kind = aSymbol ]
]

{ #category : 'testing' }
BslValidationReport >> hasErrors [

	^ findings anySatisfy: [ :each | each isError ]
]

{ #category : 'accessing' }
BslValidationReport >> infos [

	^ findings select: [ :each | each isInfo ]
]

{ #category : 'initialization' }
BslValidationReport >> initialize [

	super initialize.
	findings := OrderedCollection new
]

{ #category : 'testing' }
BslValidationReport >> isEmpty [

	^ findings isEmpty
]

{ #category : 'removing' }
BslValidationReport >> removeMarkedAsWrongOf: aBaselineClassName [
	"Drop the findings the user marked as wrong for this baseline (BslWrongFindings)"

	findings removeAllSuchThat: [ :each | BslWrongFindings isMarked: each of: aBaselineClassName ]
]

{ #category : 'accessing' }
BslValidationReport >> warnings [

	^ findings select: [ :each | each isWarning ]
]
