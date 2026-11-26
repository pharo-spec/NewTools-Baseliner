"
I report a group that includes nothing (warning `#emptyGroup`): loading it loads nothing, which is rarely what was meant. It is often a group whose members were removed or renamed, or one waiting for packages never added.

For example:

```
spec package: 'Core'.
spec group: 'Tests' with: #(  )
```

I report `The group 'Tests' includes nothing`.

The fix is to add the members to the group, or to remove it (and the places that load it).

## Examples

```
BslEmptyGroupCheck exampleProblem
```

## Design Rationale

- I do not report unused groups: groups such as `Tests` are loaded from outside the baseline (`Metacello new ... load: 'Tests'`), so a group no other declaration names is normal.

"
Class {
	#name : 'BslEmptyGroupCheck',
	#superclass : 'BslCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'private - demo' }
BslEmptyGroupCheck class >> demoDeclarations [

	^ 'spec package: ''Core''.
		spec group: ''Tests'' with: #(  )'
]

{ #category : 'checking' }
BslEmptyGroupCheck >> check: aValidationContext [
	"A group that includes nothing: loading it loads nothing, which is rarely what was meant"

	aValidationContext loadableSpecs select: [ :spec | spec isGroupSpec and: [ spec includes isEmpty ] ] thenDo: [ :group |
		aValidationContext add:
			((BslFinding warningKind: #emptyGroup subject: group name text: ('The group ''{1}'' includes nothing' format: { group name }))
				 addFix: (BslRemoveGroup name: group name);
				 yourself) ]
]
