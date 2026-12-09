"
I am the root of the checks of the validator: each subclass looks for one kind of problem in a baseline and reports it as `BslFinding`s.

## Examples

```
BslCheck exampleProblem
```

## Design Rationale

- One class per problem kind: a check can be run alone (`BslValidator>>checks:`), tested alone, and given fixes later.
- A check reads either the version spec the constructor builds, which knows what Metacello understood, or the source, which knows where things are written and what the constructor forgets (the kind a name was first declared with, the code that is not a declaration). `needsVersion` says which; the validator does not run a check needing the version under a profile where the baseline cannot be read.
- Each subclass shows its problem in its class comment: a baseline that has it and the findings it gives, which `exampleProblem` runs (from `demoDeclarations`).
- `level` says whether a check reads only the baseline (1) or also the code and the repository (2, see `BslCodeCheck`).
- Shared helpers to walk the declaration methods and build findings are here, private.

## Usage

`BslCheck class>>allChecks` creates one instance of each concrete subclass; `BslValidator>>validate` sends `check:` with a `BslValidationContext` under each profile. Subclasses implement `check:` and, when they read only the source, `needsVersion`. Checks keep no state between two `check:`, except `BslRequirementCycleCheck` during one.

"
Class {
	#name : 'BslCheck',
	#superclass : 'Object',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'accessing' }
BslCheck class >> allChecks [
	"One instance of each concrete check, sorted by name so that reports come in a stable order"

	^ ((self allSubclasses reject: [ :each | each isAbstract ]) sorted: [ :a :b | a name <= b name ]) collect: [ :each | each new ]
]

{ #category : 'accessing' }
BslCheck class >> defaultChecks [
	"The checks a validator runs when none are given: all of them but the optional ones"

	^ self allChecks reject: [ :each | each class isOptional ]
]

{ #category : 'private - demo' }
BslCheck class >> demoDeclarations [
	"The declarations of a baseline showing the problem my check reports, the one of my class comment"

	^ BslUndeclaredNameCheck demoDeclarations
]

{ #category : 'private - demo' }
BslCheck class >> demoReport [
	"What my check alone finds in the baseline of demoDeclarations"

	^ (BslValidator on: (BslBaselineDocument onCommonDeclarations: self demoDeclarations))
		  checks: { self instanceCheck };
		  validate
]

{ #category : 'examples' }
BslCheck class >> exampleProblem [
	"The findings of the check of the receiver on a baseline showing its problem, the one of its class comment"

	<example>
	^ self demoReport inspect
]

{ #category : 'instances' }
BslCheck class >> instanceCheck [
	"The receiver itself, or, from the abstract class, the check of undeclared names"

	<sampleInstance>
	self isAbstract ifTrue: [ ^ BslUndeclaredNameCheck new ].
	^ self new
]

{ #category : 'testing' }
BslCheck class >> isAbstract [

	^ self = BslCheck
]

{ #category : 'accessing' }
BslCheck class >> isOptional [
	"An optional check runs only when asked for explicitly (BslValidator>>checks:); the validator leaves it out of defaultChecks"

	^ false
]

{ #category : 'checking' }
BslCheck >> check: aValidationContext [
	"Add to aValidationContext what I find in its document under its profile"

	self subclassResponsibility
]

{ #category : 'private' }
BslCheck >> declarationMethodsOf: aValidationContext do: aBlock [
	"Evaluate aBlock with the parse tree and the selector of each method that declares (the baseline method and its helpers), not the methods the doits run"

	aValidationContext document declarationMethods do: [ :selector |
		aBlock value: (OCParser parseMethod: (aValidationContext document sourceOf: selector)) value: selector ]
]

{ #category : 'private' }
BslCheck >> isSpecArgument: aNode in: aMethodNode [
	"Whether aNode is an argument of aMethodNode: the spec the constructor passes to the baseline method and its helpers"

	^ aNode isVariable and: [ aMethodNode argumentNames includes: aNode name ]
]

{ #category : 'checking' }
BslCheck >> level [
	"1 for the checks inside the baseline, 2 for the checks against the code of its packages, which need it loaded"

	^ 1
]

{ #category : 'private' }
BslCheck >> namesUsedBy: aSpec [
	"The names a group includes, or a package requires"

	aSpec isGroupSpec ifTrue: [ ^ aSpec includes ].
	aSpec isPackageSpec ifTrue: [ ^ aSpec requires ].
	^ #(  )
]

{ #category : 'checking' }
BslCheck >> needsVersion [
	"Whether I read the version spec, which a baseline that cannot be read under a profile does not have. The checks that read only the source answer false"

	^ true
]

{ #category : 'private' }
BslCheck >> warning: aSymbol subject: aString text: aText at: aSourceLocation [

	^ (BslFinding warningKind: aSymbol subject: aString text: aText)
		  location: aSourceLocation;
		  yourself
]
