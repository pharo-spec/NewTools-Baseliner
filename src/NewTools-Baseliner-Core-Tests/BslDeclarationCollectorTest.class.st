"
I test `BslDeclarationCollector`: the declarations it finds in a baseline source, in helper methods and in nested `for:` blocks, with their locations, and the profiles they apply to.
"
Class {
	#name : 'BslDeclarationCollectorTest',
	#superclass : 'BslBaselineTestCase',
	#category : 'NewTools-Baseliner-Core-Tests',
	#package : 'NewTools-Baseliner-Core-Tests'
}

{ #category : 'tests' }
BslDeclarationCollectorTest >> testAppliesToTheProfilesOfItsBlocks [

	| declaration |
	declaration := (self documentWithBaseline: 'spec for: #gemstone do: [ spec package: ''A'' ]') declarations first.
	self assert: (declaration appliesTo: (BslProfile platform: #gemstone)).
	self deny: (declaration appliesTo: BslProfile current)
]

{ #category : 'tests' }
BslDeclarationCollectorTest >> testAttributesOfABlock [

	self assert: (self documentWithBaseline: 'spec package: ''A''') declarations first attributeLevels equals: #( #( #common ) )
]

{ #category : 'tests' }
BslDeclarationCollectorTest >> testAttributesOfNestedBlocks [

	| document |
	document := self documentWithBaseline: 'spec for: #( #pharo #gemstone ) do: [ spec package: ''A'' ]'.
	self assert: document declarations first attributeLevels equals: #( #( #common ) #( #pharo #gemstone ) )
]

{ #category : 'tests' }
BslDeclarationCollectorTest >> testCopySource [

	| document |
	document := self documentWithBaseline: 'spec
		baseline: ''P'' with: [ spec repository: ''github://o/p:v1/src'' ];
		project: ''R'' copyFrom: ''P'' with: [ spec loads: #( ''Tests'' ) ]'.
	self assert: document declarations first copySource isNil.
	self assert: document declarations last copySource equals: 'P'
]

{ #category : 'tests' }
BslDeclarationCollectorTest >> testDeclarationMethods [

	| document |
	document := self documentWithMethods: { 'baseline: spec
	<baseline>
	spec for: #common do: [ self packagesIn: spec. spec package: ''B'' with: [ spec postLoadDoIt: #afterLoad ] ]'. 'packagesIn: spec
	spec package: ''A'''. 'afterLoad
	Smalltalk at: #Foo put: 1' }.
	self assert: document declarationMethods asSet equals: #( #baseline: #packagesIn: ) asSet
]

{ #category : 'tests' }
BslDeclarationCollectorTest >> testDeclarationOutsideBlocksHasNoAttributes [

	| document |
	document := self documentWithMethods: { 'baseline: spec
	<baseline>
	spec package: ''A''' }.
	self assert: document declarations first attributeLevels isEmpty
]

{ #category : 'tests' }
BslDeclarationCollectorTest >> testDeclarationsInAProfile [

	| document |
	document := self documentWithBaseline: 'spec package: ''A''. spec for: #gemstone do: [ spec package: ''B'' ]'.
	self assert: ((document declarationsIn: BslProfile current) collect: [ :each | each name ] as: Array) equals: #( 'A' ).
	self
		assert: ((document declarationsIn: (BslProfile platform: #gemstone)) collect: [ :each | each name ] as: Array)
		equals: #( 'A' 'B' )
]

{ #category : 'tests' }
BslDeclarationCollectorTest >> testHelperCalledTwiceDeclaresTwice [

	| document |
	document := self documentWithMethods: { 'baseline: spec
	<baseline>
	spec for: #pharo do: [ self packagesIn: spec ].
	spec for: #gemstone do: [ self packagesIn: spec ]'. 'packagesIn: spec
	spec package: ''A''' }.
	self
		assert: (document declarations collect: [ :each | each attributeLevels ] as: Array)
		equals: #( #( #( #pharo ) ) #( #( #gemstone ) ) )
]

{ #category : 'tests' }
BslDeclarationCollectorTest >> testHelperDeclarationsGetTheAttributesOfTheirCall [

	| document declaration |
	document := self documentWithMethods: { 'baseline: spec
	<baseline>
	spec for: #pharo do: [ self packagesIn: spec ]'. 'packagesIn: spec
	spec package: ''A''' }.
	declaration := document declarations first.
	self assert: declaration selector equals: #packagesIn:.
	self assert: declaration attributeLevels equals: #( #( #pharo ) )
]

{ #category : 'tests' }
BslDeclarationCollectorTest >> testKindsOfDeclarations [

	| document |
	document := self documentWithBaseline: 'spec
		baseline: ''P'' with: [ spec repository: ''github://o/p:v1/src'' ];
		project: ''Q'' with: [ spec className: ''BaselineOfP''; repository: ''github://o/p:v1/src'' ];
		project: ''R'' copyFrom: ''P'' with: [ spec loads: #( ''Tests'' ) ];
		package: ''A'';
		package: ''B'' with: [ spec requires: #( ''A'' ) ];
		group: ''G'' with: #( ''A'' )'.
	self assert: (document declarations collect: [ :each | each name -> each kind ] as: Array) equals: {
		('P' -> #project).
		('Q' -> #project).
		('R' -> #project).
		('A' -> #package).
		('B' -> #package).
		('G' -> #group) }
]

{ #category : 'tests' }
BslDeclarationCollectorTest >> testLocationIsTheDeclaringMessage [

	| document declaration |
	document := self documentWithBaseline: 'spec package: ''A''; package: ''B'' with: [ spec requires: #( ''A'' ) ]'.
	declaration := document declarations last.
	self assert: declaration location selector equals: #baseline:.
	self assert: ((declaration location textIn: document) beginsWith: 'package: ''B'' with:')
]

{ #category : 'tests' }
BslDeclarationCollectorTest >> testNameThatIsNotALiteralIsNotADeclaration [

	self assert: (self documentWithBaseline: 'spec package: self class name') declarations isEmpty
]

{ #category : 'tests' }
BslDeclarationCollectorTest >> testPackageDeclaration [

	| declaration |
	declaration := (self documentWithBaseline: 'spec package: ''A''') declarations first.
	self assert: declaration name equals: 'A'.
	self assert: declaration isPackage.
	self assert: declaration selector equals: #baseline:
]

{ #category : 'tests' }
BslDeclarationCollectorTest >> testRecursiveHelpersTerminate [

	| document |
	document := self documentWithMethods: { 'baseline: spec
	<baseline>
	self packagesIn: spec'. 'packagesIn: spec
	spec package: ''A''.
	self packagesIn: spec' }.
	self assert: document declarations size equals: 1
]
