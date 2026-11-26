"
I report a package that requires, or a group that includes, a name the baseline does not declare: no package, group or project of that name exists under the profile (error `#undeclaredName`).

Metacello reads such a baseline without complaint, and fails only at load time, when it orders the packages to load (`MetacelloNameNotDefinedError`). The usual causes are a typo, a renamed package, a project forgotten, or a name declared only in the `for:` block of another platform.

For example, in this baseline `Model` is never declared, and the group `default` names `Tests`, which is not declared either:

```
spec package: 'Core'.
spec package: 'UI' with: [ spec requires: #( 'Core' 'Model' ) ].
spec group: 'default' with: #( 'UI' 'Tests' )
```

I report:
- `'UI' requires 'Model', which the baseline does not declare`
- `'default' includes 'Tests', which the baseline does not declare`

The fix is to declare the missing package, group or project, or to remove the name from the requirement or the group. The finding points at the declaration that names it (`package: 'UI' with:`).

## Examples

```
BslUndeclaredNameCheck exampleProblem
```

## Design Rationale

- I look up each name in the version spec of the profile, so a name declared only for another platform is undeclared here, and reported with this profile only.

"
Class {
	#name : 'BslUndeclaredNameCheck',
	#superclass : 'BslCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'private - demo' }
BslUndeclaredNameCheck class >> demoDeclarations [

	^ 'spec package: ''Core''.
		spec package: ''UI'' with: [ spec requires: #( ''Core'' ''Model'' ) ].
		spec group: ''default'' with: #( ''UI'' ''Tests'' )'
]

{ #category : 'checking' }
BslUndeclaredNameCheck >> check: aValidationContext [
	"A package requiring, or a group including, a name the version does not declare"

	aValidationContext loadableSpecs do: [ :spec |
		(self namesUsedBy: spec) do: [ :name |
			(aValidationContext version packageNamed: name ifAbsent: [ nil ]) ifNil: [
				aValidationContext add: ((BslFinding
					  errorKind: #undeclaredName
					  subject: spec name
					  text: ('''{1}'' {2} ''{3}'', which the baseline does not declare' format: {
						   spec name.
						   (spec isGroupSpec
							    ifTrue: [ 'includes' ]
							    ifFalse: [ 'requires' ]).
						   name }))
						 addFix: (BslAddPackage name: name);
						 addFix: (self fixDropping: name from: spec);
						 yourself) ] ] ]
]

{ #category : 'private' }
BslUndeclaredNameCheck >> fixDropping: aName from: aSpec [
	"The transformation removing aName from the requirements of the package aSpec, or from the members of the group aSpec"

	^ aSpec isGroupSpec
		  ifTrue: [ BslRemoveGroupMember group: aSpec name member: aName ]
		  ifFalse: [ BslRemoveRequirement package: aSpec name requirement: aName ]
]
