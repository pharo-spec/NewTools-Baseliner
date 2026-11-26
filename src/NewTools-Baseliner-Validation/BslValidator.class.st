"
I validate a baseline: I run each check under each profile of a `BslBaselineDocument` and answer a `BslValidationReport`.

This is level 1 of the validation: what can be found inside the baseline, without its packages or the baselines it depends on.

## Examples

```
BslValidator exampleWithProblems.
BslValidator exampleMetacello
```

## Design Rationale

- A baseline that Metacello cannot read under a profile gives an `#unreadableBaseline` error with the message of Metacello. The checks that read the version spec (`BslCheck>>needsVersion`) are skipped there; the checks that read the source still run, because the read often fails on the very problem they explain (a conflict of kinds, an unknown copy source).
- The checks are objects, all the concrete subclasses of `BslCheck` by default (`checks:` changes them), so a check can be added without changing me.

## Usage

Create me with `on:`, then send `validate`, as many times as needed: each send answers a new report. `validateAllBaselinesInImage` on my class side runs me on every baseline of the image, to try the checks on real baselines.

"
Class {
	#name : 'BslValidator',
	#superclass : 'Object',
	#instVars : [
		'document',
		'checks'
	],
	#category : 'NewTools-Baseliner-Validation-Validator',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Validator'
}

{ #category : 'examples' }
BslValidator class >> exampleMetacello [
	"The report on the baseline of Metacello: it has no finding"

	<example>
	^ (self on: BslBaselineDocument instanceMetacello) validate inspect
]

{ #category : 'examples' }
BslValidator class >> exampleWithProblems [
	"The report on a small baseline with one problem of most kinds"

	<example>
	^ self instanceWithProblems validate inspect
]

{ #category : 'instances' }
BslValidator class >> instanceWithProblems [

	<sampleInstance>
	^ self on: BslBaselineDocument instanceWithProblems
]

{ #category : 'instance creation' }
BslValidator class >> on: aDocument [

	^ self new
		  setDocument: aDocument;
		  yourself
]

{ #category : 'corpus' }
BslValidator class >> validateAllBaselinesInImage [
	"The report on each BaselineOf class of the image, by class name: a way to try the checks on real baselines. It reads many baselines and takes a while"

	^ (BaselineOf allSubclasses reject: [ :each | each isAnonymous ])
		  collect: [ :each | each name -> (self on: (BslBaselineDocument onClass: each)) validate ]
		  as: OrderedDictionary
]

{ #category : 'accessing' }
BslValidator >> checks [

	^ checks ifNil: [ checks := BslCheck allChecks ]
]

{ #category : 'accessing' }
BslValidator >> checks: aCollection [

	checks := aCollection
]

{ #category : 'accessing' }
BslValidator >> setDocument: aDocument [

	document := aDocument
]

{ #category : 'validating' }
BslValidator >> validate [
	"Run my checks under each profile of my document. A finding made under several profiles is reported once, with all of them"

	| report |
	report := BslValidationReport new.
	document profiles do: [ :profile |
		| context |
		context := BslValidationContext
			           document: document
			           profile: profile
			           version: (self versionFor: profile into: report)
			           report: report.
		self checks do: [ :check | (check needsVersion and: [ context version isNil ]) ifFalse: [ check check: context ] ] ].
	^ report
]

{ #category : 'validating' }
BslValidator >> versionFor: aProfile into: aReport [
	"The version spec of my document under aProfile, or nil after adding to aReport why it cannot be read"

	^ [ document versionFor: aProfile ]
		  on: Error
		  do: [ :error |
			  aReport add: ((BslFinding
				    errorKind: #unreadableBaseline
				    subject: document baselineClassName
				    text: 'The baseline cannot be read: ' , error messageText)
					   addProfile: aProfile;
					   yourself).
			  nil ]
]
