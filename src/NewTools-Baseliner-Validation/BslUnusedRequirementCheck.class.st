"
I report a package that requires another package of the baseline that its code does not use (info `#unusedRequirement`).

Such a requirement only orders the loading. It is sometimes meant (a package of extensions loaded after what it overrides, a test package needing its fixtures loaded first), so it is an info: worth a look, not necessarily wrong.

For example, with the code of the Baseliner, in this edited baseline:

```
spec package: 'NewTools-Baseliner-Core'.
spec package: 'NewTools-Baseliner-Validation' with: [ spec requires: #( 'NewTools-Baseliner-Core' ) ].
spec package: 'NewTools-Baseliner-Core-Tests' with: [ spec requires: #( 'NewTools-Baseliner-Core' 'NewTools-Baseliner-Validation' ) ]
```

I report `'NewTools-Baseliner-Core-Tests' requires 'NewTools-Baseliner-Validation' but its code does not use it`.

The fix, when the requirement is not wanted, is to remove it from the `requires:`.

## Examples

```
BslUnusedRequirementCheck exampleProblem
```

## Design Rationale

- Requirements on groups and projects are not looked at: requiring them is often a way to load something first, and not all their packages are meant to be used.
- A required package that is not loaded is not looked at either: `BslMissingPackageCheck` reports it.

"
Class {
	#name : 'BslUnusedRequirementCheck',
	#superclass : 'BslCodeCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'private - demo' }
BslUnusedRequirementCheck class >> demoDeclarations [

	^ 'spec package: ''NewTools-Baseliner-Core''.
		spec package: ''NewTools-Baseliner-Validation'' with: [ spec requires: #( ''NewTools-Baseliner-Core'' ) ].
		spec package: ''NewTools-Baseliner-Core-Tests'' with: [ spec requires: #( ''NewTools-Baseliner-Core'' ''NewTools-Baseliner-Validation'' ) ]'
]

{ #category : 'checking' }
BslUnusedRequirementCheck >> check: aValidationContext [
	"A package requiring another package of the baseline that its code does not use. Requirements on groups and projects are not looked at: they are often there to load something first"

	(self packageSpecsOf: aValidationContext) do: [ :spec |
		aValidationContext addAll: (spec requires
			 select: [ :required |
				 (aValidationContext code includesPackage: required) and: [
					 (aValidationContext code doesPackage: spec name use: required) not ] ]
			 thenCollect: [ :required |
				 (BslFinding
					  infoKind: #unusedRequirement
					  subject: spec name
					  text: ('''{1}'' requires ''{2}'' but its code does not use it' format: {
						   spec name.
						   required }))
					 addFix: (BslRemoveRequirement package: spec name requirement: required);
					 yourself ]) ]
]
