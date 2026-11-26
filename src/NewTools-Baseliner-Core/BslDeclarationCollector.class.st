"
I find the declarations of a baseline in its source: I walk the parse tree of its `baseline:` method and of the helper methods it calls with `self`, and collect a `BslDeclaration` for each package, group and project declared, with the `for:` blocks around it.

`BslBaselineDocument>>collector` creates me and keeps me; the document answers my `declarations` and my `declarationMethods` (the methods that declare, as opposed to the methods the doits run).

## Examples

```
BslDeclarationCollector exampleMetacello
```

## Design Rationale

- I only parse: I compile and run nothing, so I work on any source, even one Metacello cannot read.
- I follow helper methods because baselines often split their declarations (`self declarePackagesIn: spec`). A helper called twice under the same `for:` blocks is walked once.
- The receivers are compared by name (`self`), since a parse tree without semantic analysis does not know which variable is `self`.

## Usage

I am used once: `collect` fills me, and my answers do not change afterwards.

"
Class {
	#name : 'BslDeclarationCollector',
	#superclass : 'Object',
	#instVars : [
		'document',
		'declarations',
		'levels',
		'visited',
		'declarationMethods'
	],
	#category : 'NewTools-Baseliner-Core',
	#package : 'NewTools-Baseliner-Core'
}

{ #category : 'examples' }
BslDeclarationCollector class >> exampleMetacello [
	"The declarations of the baseline of Metacello, collected from its source"

	<example>
	^ (self on: BslBaselineDocument instanceMetacello)
		  collect;
		  inspect
]

{ #category : 'instances' }
BslDeclarationCollector class >> instanceWithProblems [

	<sampleInstance>
	^ self on: BslBaselineDocument instanceWithProblems
]

{ #category : 'instance creation' }
BslDeclarationCollector class >> on: aDocument [

	^ self new
		  setDocument: aDocument;
		  yourself
]

{ #category : 'collecting' }
BslDeclarationCollector >> collect [
	"Walk the baseline method of my document, and the helper methods it calls on self, recording each declaration with the for:do: blocks it is in"

	declarations := OrderedCollection new.
	declarationMethods := OrderedCollection new.
	levels := OrderedCollection new.
	visited := Set new.
	self walkMethod: document baselineSelector
]

{ #category : 'collecting' }
BslDeclarationCollector >> declarationMethods [
	"The selectors of the baseline method and of the helper methods it reaches: the methods that declare, unlike the methods its doits run"

	^ declarationMethods asArray
]

{ #category : 'collecting' }
BslDeclarationCollector >> declarations [
	"The declarations, in the order the baseline makes them"

	^ declarations asArray
]

{ #category : 'private' }
BslDeclarationCollector >> isDeclaration: aNode [
	"A message declaring a package, a group or a project by a literal name (and a literal source for project:copyFrom:with:)"

	(BslDeclaration kindsBySelector includesKey: aNode selector) ifFalse: [ ^ false ].
	(aNode arguments first isLiteralNode and: [ aNode arguments first value isString ]) ifFalse: [ ^ false ].
	^ aNode selector ~= #project:copyFrom:with: or: [
		  aNode arguments second isLiteralNode and: [ aNode arguments second value isString ] ]
]

{ #category : 'private' }
BslDeclarationCollector >> isForBlock: aNode [

	^ aNode selector = #for:do: and: [ aNode arguments first isLiteralNode and: [ aNode arguments last isBlock ] ]
]

{ #category : 'private' }
BslDeclarationCollector >> isHelperCall: aNode [
	"A message to self implemented by the baseline class. The methods are parsed without semantic analysis, so self is recognised by its name"

	^ aNode receiver isVariable and: [ aNode receiver name = #self and: [ document selectors includes: aNode selector ] ]
]

{ #category : 'collecting' }
BslDeclarationCollector >> setDocument: aDocument [

	document := aDocument
]

{ #category : 'private' }
BslDeclarationCollector >> walk: aNode in: aSelector [

	aNode isMessage ifTrue: [
		(self isForBlock: aNode) ifTrue: [ ^ self walkForBlock: aNode in: aSelector ].
		(self isDeclaration: aNode) ifTrue: [
			declarations add: (BslDeclaration node: aNode selector: aSelector attributeLevels: levels asArray) ].
		(self isHelperCall: aNode) ifTrue: [ self walkMethod: aNode selector ] ].
	aNode children do: [ :each | self walk: each in: aSelector ]
]

{ #category : 'private' }
BslDeclarationCollector >> walkForBlock: aNode in: aSelector [

	| attributes |
	attributes := aNode arguments first value.
	levels addLast: (attributes isSymbol
		 ifTrue: [ { attributes } ]
		 ifFalse: [ attributes asArray ]).
	[ self walk: aNode arguments last body in: aSelector ] ensure: [ levels removeLast ]
]

{ #category : 'private' }
BslDeclarationCollector >> walkMethod: aSelector [
	"A helper is walked once for each set of blocks it is called from"

	| key |
	key := aSelector -> levels asArray.
	(visited includes: key) ifTrue: [ ^ self ].
	visited add: key.
	(declarationMethods includes: aSelector) ifFalse: [ declarationMethods add: aSelector ].
	self walk: (OCParser parseMethod: (document sourceOf: aSelector)) in: aSelector
]
