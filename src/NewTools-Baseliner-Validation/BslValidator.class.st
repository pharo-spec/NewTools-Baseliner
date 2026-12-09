"
I validate a baseline: I run each check under each profile of a `BslBaselineDocument` and answer a `BslValidationReport`.

Level 1, by default, finds what is wrong inside the baseline. Level 2, when I am given a package organizer (`packageOrganizer:`, usually `PackageOrganizer default`), also compares the baseline with the code of its packages and its repository (subclasses of `BslCodeCheck`). The code checks run under the profile of this image only.

## Examples

```
BslValidator exampleWithProblems.
BslValidator exampleMetacello
```

## Design Rationale

- A baseline that Metacello cannot read under a profile gives an `#unreadableBaseline` error with the message of Metacello. The checks that read the version spec (`BslCheck>>needsVersion`) are skipped there; the checks that read the source still run, because the read often fails on the very problem they explain (a conflict of kinds, an unknown copy source).
- The checks are objects, all the concrete subclasses of `BslCheck` by default (`checks:` changes them), so a check can be added without changing me.

## Usage

Create me with `on:`, restrict me to some profiles with `profiles:` if needed (the Baseliner validates the profile it shows only), then send `validate`, as many times as needed: each send answers a new report. `validateAllBaselinesInImage` on my class side runs me on every baseline of the image, to try the checks on real baselines.

"
Class {
	#name : 'BslValidator',
	#superclass : 'Object',
	#instVars : [
		'document',
		'checks',
		'packageOrganizer',
		'code',
		'profiles'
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

{ #category : 'validating' }
BslValidator >> canRun: aCheck in: aValidationContext [
	"Whether aValidationContext has what aCheck reads: the version spec, the code"

	(aCheck needsVersion and: [ aValidationContext version isNil ]) ifTrue: [ ^ false ].
	^ aCheck level < 2 or: [ aValidationContext code isNotNil ]
]

{ #category : 'accessing' }
BslValidator >> checks [

	^ checks ifNil: [ checks := BslCheck defaultChecks ]
]

{ #category : 'accessing' }
BslValidator >> checks: aCollection [

	checks := aCollection
]

{ #category : 'accessing' }
BslValidator >> code [
	"The dependencies of the code of every package the baseline declares under any profile, computed once"

	packageOrganizer ifNil: [ ^ nil ].
	^ code ifNil: [
		  code := BslCodeDependencies
			          onPackagesNamed: (document declarations select: [ :each | each isPackage ] thenCollect: [ :each | each name ]) asSet
			          in: packageOrganizer ]
]

{ #category : 'validating' }
BslValidator >> explainBaselineFailure: anError in: aContext on: aStream [

	aStream
		nextPutAll: 'The baseline method of ';
		nextPutAll: document baselineClassName;
		nextPutAll: ' failed while building its spec, so the Baseliner cannot see what it declares.';
		cr;
		cr;
		nextPutAll: 'Error: ';
		nextPutAll: anError class name;
		nextPutAll: ': ';
		nextPutAll: anError messageText;
		cr;
		nextPutAll: 'In the method: ';
		nextPutAll: aContext selector;
		cr;
		cr;
		nextPutAll:
			'The Baseliner runs the baseline in a sandbox, without loading anything. Common causes: the method sends a message the baseline does not define, reads a class or global that is not in this image, or depends on the image (Smalltalk at:, file access). Metacello may still load it, but the Baseliner cannot read it until that code is removed or guarded.'
]

{ #category : 'validating' }
BslValidator >> explainToolFailure: anError on: aStream [

	aStream
		nextPutAll: 'The Baseliner could not read ';
		nextPutAll: document baselineClassName;
		nextPutAll: ', but the baseline is not at fault: the error happened in the Baseliner, before any of the baseline''s code ran.';
		cr;
		cr.
	(anError isKindOf: UndeclaredVariableRead)
		ifTrue: [
				aStream
					nextPutAll: 'The class ';
					nextPutAll: anError variable name;
					nextPutAll: ' is missing from this image. The Baseliner reads every baseline through it, so no baseline can be read here.';
					cr;
					cr;
					nextPutAll: 'What to do: ';
					nextPutAll: ((anError variable name beginsWith: 'MetacelloMVS')
							 ifTrue: [
								 'MetacelloMVS classes come with the package Metacello-MVS, part of Pharo 15. Use a Pharo 15 image, or load Metacello-MVS in this one.' ]
							 ifFalse: [ 'load the package that defines this class, then refresh.' ]) ]
		ifFalse: [
				aStream
					nextPutAll: 'Error: ';
					nextPutAll: anError class name;
					nextPutAll: ': ';
					nextPutAll: anError messageText;
					cr;
					nextPutAll: 'Signaled in: ';
					print: anError signalerContext method;
					cr;
					cr;
					nextPutAll: 'What to do: report it to the Baseliner with this text.' ]
]

{ #category : 'validating' }
BslValidator >> explanationOfUnreadable: anError [
	"Why my document cannot be read: the Baseliner itself failed before running the baseline (most often a class it needs is missing from this image), or the baseline method failed while building its spec"

	| baselineContext |
	baselineContext := anError signalerContext findContextSuchThat: [ :each | each receiver isKindOf: BaselineOf ].
	^ String streamContents: [ :stream |
			  baselineContext
				  ifNil: [ self explainToolFailure: anError on: stream ]
				  ifNotNil: [ self explainBaselineFailure: anError in: baselineContext on: stream ] ]
]

{ #category : 'accessing' }
BslValidator >> level [
	"The level of the checks I run: 1 inside the baseline, 2 also against the code, when I have a package organizer"

	^ packageOrganizer ifNil: [ 1 ] ifNotNil: [ 2 ]
]

{ #category : 'accessing' }
BslValidator >> packageOrganizer: aPackageOrganizer [
	"Also check the baseline against the code of its packages in aPackageOrganizer (level 2), usually PackageOrganizer default when the packages are loaded in the image"

	packageOrganizer := aPackageOrganizer.
	code := nil
]

{ #category : 'accessing' }
BslValidator >> profiles [
	"The profiles I validate under: those given (profiles:), otherwise every profile of the document"

	^ profiles ifNil: [ document profiles ]
]

{ #category : 'accessing' }
BslValidator >> profiles: aCollection [
	"Validate only under the profiles of aCollection, instead of every profile of the document"

	profiles := aCollection
]

{ #category : 'accessing' }
BslValidator >> setDocument: aDocument [

	document := aDocument
]

{ #category : 'validating' }
BslValidator >> validate [
	"Run my checks of my level under each of my profiles. A finding made under several profiles is reported once, with all of them. The checks against the code run under the profile of this image only: the code is the one of this image. The findings the user marked as wrong for this baseline (BslWrongFindings) are left out"

	| report checksToRun |
	report := BslValidationReport new.
	checksToRun := self checks select: [ :each | each level <= self level ].
	self profiles do: [ :profile |
		| context |
		context := BslValidationContext
			           document: document
			           profile: profile
			           version: (self versionFor: profile into: report)
			           report: report.
		profile = BslProfile current ifTrue: [ context code: self code ].
		checksToRun do: [ :check | (self canRun: check in: context) ifTrue: [ check check: context ] ] ].
	report removeMarkedAsWrongOf: document baselineClassName.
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
						   explanation: (self explanationOfUnreadable: error);
						   yourself).
				  nil ]
]
