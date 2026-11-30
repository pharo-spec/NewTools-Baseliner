"
I report a pre or post load doit (of the baseline, of a package or of a project) that the baseline class does not understand (error `#missingDoIt`).

A doit names a method of the baseline that Metacello sends before or after loading: a hook to initialize or register things. Metacello does not check it when it reads the baseline, so a missing method makes the load fail in the middle, with part of the code loaded.

For example, when the baseline has no method `registerTools`:

```
spec package: 'UI' with: [ spec postLoadDoIt: #registerTools ]
```

I report `The post load doit #registerTools of 'UI' is not a method of the baseline`.

My finding has a fix removing the doit (`BslRemoveLoadDoIt`), for a hook that is not needed. The Baseliner also offers to define the method: it opens the code browser on the baseline class with the selector and its arguments, not compiled (`StBaselinerPresenter>>defineMethodActionsFor:`). Correcting the selector is left to the user.

## Examples

```
BslMissingDoItCheck exampleProblem
```

## Design Rationale

- I ask the baseline class read by the sandbox, so inherited methods count: a doit implemented in `BaselineOf` or in a superclass of the baseline is fine.

"
Class {
	#name : 'BslMissingDoItCheck',
	#superclass : 'BslCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'private - demo' }
BslMissingDoItCheck class >> demoDeclarations [

	^ 'spec package: ''UI'' with: [ spec postLoadDoIt: #registerTools ]'
]

{ #category : 'checking' }
BslMissingDoItCheck >> check: aValidationContext [
	"A pre or post load doit that the baseline class does not understand: Metacello performs it on the baseline during the load, and fails there"

	self checkDoItsOf: aValidationContext version named: aValidationContext document baselineClassName in: aValidationContext.
	aValidationContext loadableSpecs do: [ :spec |
		spec isPackageSpec ifTrue: [ self checkDoItsOf: spec named: spec name in: aValidationContext ].
		spec isProjectReferenceSpec ifTrue: [ self checkDoItsOf: spec referencedSpec named: spec name in: aValidationContext ] ]
]

{ #category : 'checking' }
BslMissingDoItCheck >> checkDoItsOf: aSpec named: aString in: aValidationContext [
	"Report each doit of aSpec, the package or project aString or the baseline itself, that the baseline class does not understand; the fix removes it"

	{
		('pre' -> aSpec preLoadDoIt value).
		('post' -> aSpec postLoadDoIt value) }
		select: [ :each | each value isNotNil and: [ (aValidationContext document baselineClass canUnderstand: each value) not ] ]
		thenDo: [ :each |
			aValidationContext add: ((BslFinding
				  errorKind: #missingDoIt
				  subject: aString
				  text: ('The {1} load doit #{2} of ''{3}'' is not a method of the baseline' format: {
					   each key.
					   each value.
					   aString }))
					 addFix: (BslRemoveLoadDoIt moment: each key doIt: each value of: aString);
					 yourself) ]
]
