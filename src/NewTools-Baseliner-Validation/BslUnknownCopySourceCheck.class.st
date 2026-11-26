"
I report a `project:copyFrom:with:` whose source is not declared as a project before it (error `#unknownCopySource`).

`copyFrom:` makes a new project reference from an existing one, with other `loads:`: a way to load the tests of a dependency under another name. Metacello looks the source up when it reaches the copy, so the source must be a project declared earlier. Otherwise it stops reading the baseline (""Source spec named ... not found"").

For example, the copy comes before the project it copies:

```
spec project: 'ClapTests' copyFrom: 'Clap' with: [ spec loads: #( 'Tests' ) ].
spec baseline: 'Clap' with: [ spec repository: 'github://pharo-contributions/clap-st:v1.0.0/src' ]
```

I report `'ClapTests' copies 'Clap', which is not declared as a project before it`. The validator also reports that the baseline cannot be read, with the message of Metacello.

The fix is to declare the source project before the copy, or to correct the name of the source.

## Examples

```
BslUnknownCopySourceCheck exampleProblem
```

## Design Rationale

- I report only when Metacello cannot read the baseline: a source declared with a computed name (`spec baseline: aName with:` in a helper method) is not among the declarations, but Metacello finds it.

"
Class {
	#name : 'BslUnknownCopySourceCheck',
	#superclass : 'BslCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'private - demo' }
BslUnknownCopySourceCheck class >> demoDeclarations [

	^ 'spec project: ''ClapTests'' copyFrom: ''Clap'' with: [ spec loads: #( ''Tests'' ) ].
		spec baseline: ''Clap'' with: [ spec repository: ''github://pharo-contributions/clap-st:v1.0.0/src'' ]'
]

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
