"
I report a package of the repository that the baseline declares under no profile (warning `#unusedPackageOnDisk`): Metacello never loads it, though it is committed with the others. It is often a new package someone forgot to add to the baseline.

For example, in this edited baseline of the Baseliner, which declares its other packages but forgets the validation:

```
spec package: 'NewTools-Baseliner-Core'.
spec package: 'NewTools-Baseliner-Core-Tests'.
spec package: 'NewTools-Baseliner-Transformations'.
...
```

I report:
- `The package 'NewTools-Baseliner-Validation' is in the repository, but the baseline declares it under no profile`
- `The package 'NewTools-Baseliner-Validation-Tests' is in the repository, but the baseline declares it under no profile`

The fix is to declare the package, with its requirements, or to remove it from the repository.

## Examples

```
BslUnusedPackageOnDiskCheck exampleProblem
```

## Design Rationale

- I look at the declarations of all profiles: a package declared for another platform is declared.
- Only a repository with one baseline is looked at: in a repository with several (the Pharo repository has dozens), each baseline declares only some of the packages.
- I read the repository, not the code, so I do not need the packages to be loaded. I run at level 2 with the checks that read beyond the baseline.

"
Class {
	#name : 'BslUnusedPackageOnDiskCheck',
	#superclass : 'BslCodeCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'private - demo' }
BslUnusedPackageOnDiskCheck class >> demoDeclarations [
	"The packages of the Baseliner, without the validation"

	^ 'spec package: ''NewTools-Baseliner-Core''.
		spec package: ''NewTools-Baseliner-Core-Tests''.
		spec package: ''NewTools-Baseliner-Transformations''.
		spec package: ''NewTools-Baseliner-Transformations-Tests''.
		spec package: ''NewTools-Baseliner-Release''.
		spec package: ''NewTools-Baseliner-Release-Tests''.
		spec package: ''NewTools-Baseliner-UI''.
		spec package: ''NewTools-Baseliner-UI-Tests'''
]

{ #category : 'accessing' }
BslUnusedPackageOnDiskCheck class >> isOptional [
	"Reading the packages of the repository on disk is slow, and many repositories hold packages no baseline loads on purpose: run only when the user asks for it"

	^ true
]

{ #category : 'checking' }
BslUnusedPackageOnDiskCheck >> check: aValidationContext [
	"A package of the repository that the baseline declares under no profile: Metacello never loads it, though it is committed with the others. Only a repository with this baseline alone is looked at"

	| names declared |
	names := aValidationContext document origin repositoryPackageNames ifNil: [ ^ self ].
	(names count: [ :each | each beginsWith: 'BaselineOf' ]) > 1 ifTrue: [ ^ self ].
	declared := aValidationContext document declarations collect: [ :each | each name ] as: Set.
	aValidationContext addAll:
		(names reject: [ :each | (each beginsWith: 'BaselineOf') or: [ declared includes: each ] ] thenCollect: [ :each |
			 (BslFinding
				  warningKind: #unusedPackageOnDisk
				  subject: each
				  text: ('The package ''{1}'' is in the repository, but the baseline declares it under no profile' format: { each }))
				 addFix: (BslAddPackage name: each);
				 yourself ])
]

{ #category : 'checking' }
BslUnusedPackageOnDiskCheck >> needsVersion [

	^ false
]
