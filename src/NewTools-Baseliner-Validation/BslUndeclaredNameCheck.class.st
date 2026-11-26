"
I report a package that requires, or a group that includes, a name the baseline does not declare (error `#undeclaredName`). Metacello reads such a baseline but fails when it orders the packages to load them.

See `BslCheck` for how checks are run.

"
Class {
	#name : 'BslUndeclaredNameCheck',
	#superclass : 'BslCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'checking' }
BslUndeclaredNameCheck >> check: aValidationContext [
	"A package requiring, or a group including, a name the version does not declare"

	aValidationContext loadableSpecs do: [ :spec |
		(self namesUsedBy: spec) do: [ :name |
			(aValidationContext version packageNamed: name ifAbsent: [ nil ]) ifNil: [
				aValidationContext add: (BslFinding
					 errorKind: #undeclaredName
					 subject: spec name
					 text: ('''{1}'' {2} ''{3}'', which the baseline does not declare' format: {
						  spec name.
						  (spec isGroupSpec
							   ifTrue: [ 'includes' ]
							   ifFalse: [ 'requires' ]).
						  name })) ] ] ]
]
