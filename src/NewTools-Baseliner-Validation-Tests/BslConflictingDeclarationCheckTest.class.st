"
I test `BslConflictingDeclarationCheck` alone: for each problem, a small baseline that triggers it and a close one that does not.

"
Class {
	#name : 'BslConflictingDeclarationCheckTest',
	#superclass : 'BslCheckTestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'helpers' }
BslConflictingDeclarationCheckTest >> checks [

	^ { BslConflictingDeclarationCheck new }
]

{ #category : 'tests' }
BslConflictingDeclarationCheckTest >> testAPackageThenAProjectOfTheSameNameIsAnError [

	| findings |
	findings := self findingsOfKind: #conflictingDeclaration inBaseline: 'spec package: ''X''.
		spec baseline: ''X'' with: [ spec repository: ''github://o/x:v1.0.0/src'' ]'.
	self assert: findings size equals: 1.
	self assert: findings first isError.
	self assert: findings first subject equals: 'X'.
	self assert: findings first text equals: '''X'' is declared both as a package and as a project'
]

{ #category : 'tests' }
BslConflictingDeclarationCheckTest >> testAProjectThenAPackageOfTheSameNameIsAnError [
	"Metacello silently keeps the package: the project is lost"

	self
		assert: (self textsOf: (self
			  findingsOfKind: #conflictingDeclaration
			  inBaseline: 'spec baseline: ''X'' with: [ spec repository: ''github://o/x:v1.0.0/src'' ].
		spec package: ''X'''))
		equals: #( '''X'' is declared both as a project and as a package' )
]

{ #category : 'tests' }
BslConflictingDeclarationCheckTest >> testDeclarationsOfDifferentPlatformsDoNotConflict [

	self assert: (self findingsOfKind: #conflictingDeclaration inBaseline: 'spec for: #pharo do: [ spec package: ''X'' ].
		spec for: #gemstone do: [ spec baseline: ''X'' with: [ spec repository: ''github://o/x:v1.0.0/src'' ] ]') isEmpty
]

{ #category : 'tests' }
BslConflictingDeclarationCheckTest >> testDeclaringAPackageTwiceIsFine [
	"The second declaration adds to the first"

	self assert: (self
		 findingsOfKind: #conflictingDeclaration
		 inBaseline: 'spec package: ''X''. spec package: ''X'' with: [ spec requires: #( ''Y'' ) ]. spec package: ''Y''') isEmpty
]

{ #category : 'tests - class comment' }
BslConflictingDeclarationCheckTest >> testTheExampleOfTheClassComment [

	self
		assert: (self demoTextsOf: BslConflictingDeclarationCheck)
		equals: #( '''Clap'' is declared both as a project and as a package' )
]

{ #category : 'tests' }
BslConflictingDeclarationCheckTest >> testTheFindingPointsAtTheSecondDeclaration [

	| document finding |
	document := self documentWithBaseline: 'spec package: ''X''. spec group: ''X'' with: #( ''Y'' )'.
	finding := (self findingsOfKind: #conflictingDeclaration in: document) first.
	self assert: ((finding location textIn: document) beginsWith: 'group: ''X''')
]
