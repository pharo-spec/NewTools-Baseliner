"
I report a pre or post load doit (of the baseline, of a package or of a project) that the baseline class does not understand (error `#missingDoIt`). Metacello sends it to the baseline during the load, which then fails.

See `BslCheck` for how checks are run.

"
Class {
	#name : 'BslMissingDoItCheck',
	#superclass : 'BslCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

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

	{
		('pre' -> aSpec preLoadDoIt value).
		('post' -> aSpec postLoadDoIt value) }
		select: [ :each | each value isNotNil and: [ (aValidationContext document baselineClass canUnderstand: each value) not ] ]
		thenDo: [ :each |
			aValidationContext add: (BslFinding
				 errorKind: #missingDoIt
				 subject: aString
				 text: ('The {1} load doit #{2} of ''{3}'' is not a method of the baseline' format: {
					  each key.
					  each value.
					  aString })) ]
]
