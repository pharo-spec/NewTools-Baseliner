"
I report a name declared as two kinds of spec under the same profile, such as a package and a project (error `#conflictingDeclaration`).

I read the declarations, not the version spec: depending on the order, Metacello either refuses to read the baseline or silently keeps the package, so the version spec does not show the conflict.

See `BslCheck` for how checks are run.

"
Class {
	#name : 'BslConflictingDeclarationCheck',
	#superclass : 'BslCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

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
