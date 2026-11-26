"
I report a `project:copyFrom:with:` whose source is not declared as a project before it (error `#unknownCopySource`). Metacello stops reading the baseline there.

I report only when Metacello cannot read the baseline: a source declared with a computed name is not among the declarations, but Metacello finds it.

See `BslCheck` for how checks are run.

"
Class {
	#name : 'BslUnknownCopySourceCheck',
	#superclass : 'BslCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'checking' }
BslUnknownCopySourceCheck >> check: aValidationContext [
	"A project:copyFrom:with: whose source is not declared as a project before it: Metacello stops reading the baseline there. Only reported when Metacello cannot read the baseline: a source declared with a computed name is not seen in the declarations, but Metacello finds it"

	| declarations |
	aValidationContext version ifNotNil: [ ^ self ].
	declarations := aValidationContext declarations.
	declarations doWithIndex: [ :each :index |
		each copySource ifNotNil: [ :source |
			((declarations first: index - 1) anySatisfy: [ :previous | previous isProject and: [ previous name = source ] ]) ifFalse: [
				aValidationContext add: ((BslFinding
					  errorKind: #unknownCopySource
					  subject: each name
					  text: ('''{1}'' copies ''{2}'', which is not declared as a project before it' format: {
						   each name.
						   source }))
						 location: each location;
						 yourself) ] ] ]
]

{ #category : 'checking' }
BslUnknownCopySourceCheck >> needsVersion [

	^ false
]
