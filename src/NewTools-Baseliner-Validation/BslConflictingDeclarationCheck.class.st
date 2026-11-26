"
I report a name declared as two kinds of spec under the same profile: a package and a project, a package and a group... (error `#conflictingDeclaration`).

Metacello does not handle this well, and differently depending on the order: when the package comes first, it refuses to read the baseline (""incompatible specs""); when the project comes first, it silently keeps the package and the project is lost.

For example, the project is lost here:

```
spec baseline: 'Clap' with: [ spec repository: 'github://pharo-contributions/clap-st:v1.0.0/src' ].
spec package: 'Clap'
```

I report `'Clap' is declared both as a project and as a package`, on the second declaration.

The fix is to rename one of them: a package and the project it depends on cannot share a name.

## Examples

```
BslConflictingDeclarationCheck exampleProblem
```

## Design Rationale

- I read the declarations in the source, not the version spec: in the second case the version spec only shows the package, so the conflict cannot be seen there.
- Declaring the same package twice is not a conflict: the second declaration adds to the first.

"
Class {
	#name : 'BslConflictingDeclarationCheck',
	#superclass : 'BslCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'private - demo' }
BslConflictingDeclarationCheck class >> demoDeclarations [

	^ 'spec baseline: ''Clap'' with: [ spec repository: ''github://pharo-contributions/clap-st:v1.0.0/src'' ].
		spec package: ''Clap'''
]

{ #category : 'checking' }
BslConflictingDeclarationCheck >> check: aValidationContext [
	"A name declared as two kinds of spec (package, group, project) under the same profile. Metacello either refuses to read the baseline or keeps one of them silently, depending on their order"

	aValidationContext addAll: ((aValidationContext declarations groupedBy: [ :each | each name ]) values
		 select: [ :declarations | declarations anySatisfy: [ :each | each kind ~= declarations first kind ] ]
		 thenCollect: [ :declarations | self conflictIn: declarations ])
]

{ #category : 'private' }
BslConflictingDeclarationCheck >> conflictIn: aCollectionOfDeclarations [
	"The finding on the first declaration of another kind than the first one"

	| first other |
	first := aCollectionOfDeclarations first.
	other := aCollectionOfDeclarations detect: [ :each | each kind ~= first kind ].
	^ (BslFinding
		   errorKind: #conflictingDeclaration
		   subject: first name
		   text: ('''{1}'' is declared both as a {2} and as a {3}' format: {
			    first name.
			    first kind.
			    other kind }))
		  location: other location;
		  yourself
]

{ #category : 'checking' }
BslConflictingDeclarationCheck >> needsVersion [

	^ false
]
