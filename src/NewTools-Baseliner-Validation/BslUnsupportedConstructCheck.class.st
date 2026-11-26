"
I report the code of the declaration methods that Metacello runs but that the Baseliner can read and not transform (warning `#unsupportedConstruct`):
- `includes:` on a package, which the Baseliner does not support (it should be dropped from Metacello);
- computed arguments, where a name or a list is the result of an expression rather than a literal;
- questions to the image (`Smalltalk`, `SystemVersion`, `classNamed:`..., the queries of `MetacelloMVSBaselineSandbox>>imageQueries`), which make the declarations depend on the image that loads the baseline;
- control flow (`ifTrue:`, `do:`...), which makes declarations conditional or repeated;
- `import:`.

The validator still reads such a baseline, since the constructor runs all of it. But a transformation cannot safely rewrite these places, and refuses to touch them.

For example:

```
spec package: 'Core' with: [ spec includes: #( 'Core-Extensions' ) ].
spec package: 'Core-Extensions'.
spec package: ('Core-Pharo{1}' format: #( 15 )).
(Smalltalk includesKey: #RSCanvas) ifTrue: [ spec package: 'Core-Roassal' ]
```

I report, in the order of the source:
- `includes: is not supported: declare a requires: in the other direction` (here, `Core-Extensions` requires `Core`)
- `The argument of package: is computed, so it can be read but not changed: ('Core-Pharo{1}' format: #( 15 ))`
- `The baseline asks the image (Smalltalk): what it declares depends on the image that loads it`
- `ifTrue: makes the declarations depend on a condition: they can be read but not changed`

The fix is to write the declarations with literals, and to replace questions to the image by `for:do:` blocks on platform attributes (`spec for: #'pharo15.x' do: [ ... ]`).

## Examples

```
BslUnsupportedConstructCheck exampleProblem
```

## Design Rationale

- The methods the doits run are not looked at: they run at load time and may contain any code.
- A brace array of literals (`{ 'A'. 'B' }`) counts as a literal: it reads and rewrites as one. The attributes of `for:do:` must be a real literal, since `BslDeclarationCollector` reads them only so.

"
Class {
	#name : 'BslUnsupportedConstructCheck',
	#superclass : 'BslCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'private - demo' }
BslUnsupportedConstructCheck class >> demoDeclarations [

	^ 'spec package: ''Core'' with: [ spec includes: #( ''Core-Extensions'' ) ].
		spec package: ''Core-Extensions''.
		spec package: (''Core-Pharo{1}'' format: #( 15 )).
		(Smalltalk includesKey: #RSCanvas) ifTrue: [ spec package: ''Core-Roassal'' ]'
]

{ #category : 'checking' }
BslUnsupportedConstructCheck >> check: aValidationContext [
	"Code in the methods that declare that the Baseliner can read but not transform: includes:, computed arguments, questions to the image, control flow, import:. The methods the doits run are not looked at: they run at load time and may contain any code"

	self
		declarationMethodsOf: aValidationContext
		do: [ :methodNode :selector | aValidationContext addAll: (self findingsIn: methodNode selector: selector) ]
]

{ #category : 'private' }
BslUnsupportedConstructCheck >> computedArgumentOf: aMessageNode [
	"The problem of the first argument of aMessageNode that should be a literal and is not, or nil"

	| positions |
	positions := self literalArgumentPositions at: aMessageNode selector ifAbsent: [ ^ nil ].
	^ positions
		  detect: [ :index | (self isLiteral: (aMessageNode arguments at: index) in: aMessageNode) not ]
		  ifFound: [ :index |
			  aMessageNode selector asString -> ('The argument of {1} is computed, so it can be read but not changed: {2}' format: {
				   aMessageNode selector.
				   ((aMessageNode arguments at: index) sourceCode contractTo: 60) }) ]
		  ifNone: [ nil ]
]

{ #category : 'private' }
BslUnsupportedConstructCheck >> controlFlowSelectors [

	^ #( #ifTrue: #ifFalse: #ifTrue:ifFalse: #ifFalse:ifTrue: #ifNil: #ifNotNil: #ifNil:ifNotNil: #ifNotNil:ifNil: #do: #whileTrue:
	     #whileFalse: #whileTrue #timesRepeat: #to:do: )
]

{ #category : 'private' }
BslUnsupportedConstructCheck >> findingsIn: aMethodNode selector: aSelector [
	"The findings of aMethodNode, in the order of the source"

	| problems |
	problems := aMethodNode allChildren
		            collect: [ :node | node -> (self problemOf: node in: aMethodNode) ]
		            thenSelect: [ :each | each value isNotNil ].
	^ (problems collect: [ :each |
		   self
			   warning: #unsupportedConstruct
			   subject: each value key
			   text: each value value
			   at: (BslSourceLocation selector: aSelector node: each key) ]) sorted: [ :a :b |
		  a location interval first <= b location interval first ]
]

{ #category : 'private' }
BslUnsupportedConstructCheck >> imageGlobals [
	"The globals of MetacelloMVSBaselineSandbox>>imageQueries"

	^ #( #Smalltalk #SystemVersion #BaselineOfPharo )
]

{ #category : 'private' }
BslUnsupportedConstructCheck >> imageQueryOf: aName [

	((self imageGlobals includes: aName asSymbol) or: [ self imageQuerySelectors includes: aName asSymbol ]) ifFalse: [ ^ nil ].
	^ aName asString -> ('The baseline asks the image ({1}): what it declares depends on the image that loads it' format: { aName })
]

{ #category : 'private' }
BslUnsupportedConstructCheck >> imageQuerySelectors [
	"The messages of MetacelloMVSBaselineSandbox>>imageQueries"

	^ #( #classNamed: #classNamed:ifPresent: #classNamed:ifPresent:ifAbsent: #environment )
]

{ #category : 'private' }
BslUnsupportedConstructCheck >> isLiteral: anArgumentNode in: aMessageNode [
	"A literal, or a brace array of literals ({ 'A'. 'B' }), which reads and rewrites as one. The attributes of for:do: must be a literal: BslDeclarationCollector reads them only so"

	anArgumentNode isLiteralNode ifTrue: [ ^ true ].
	aMessageNode selector = #for:do: ifTrue: [ ^ false ].
	^ anArgumentNode isDynamicArray and: [ anArgumentNode statements allSatisfy: [ :each | each isLiteralNode ] ]
]

{ #category : 'private' }
BslUnsupportedConstructCheck >> literalArgumentPositions [
	"For the messages to the spec whose arguments the transformations rewrite, the positions of these arguments"

	| positions |
	positions := Dictionary new.
	BslDeclaration kindsBySelector keysDo: [ :each | positions at: each put: #( 1 ) ].
	positions at: #group:with: put: #( 1 2 ).
	#( #requires: #loads: #repository: #className: #for:do: ) do: [ :each | positions at: each put: #( 1 ) ].
	^ positions
]

{ #category : 'checking' }
BslUnsupportedConstructCheck >> needsVersion [

	^ false
]

{ #category : 'private' }
BslUnsupportedConstructCheck >> problemOf: aNode in: aMethodNode [
	"The subject and the text of what aNode does that cannot be transformed, or nil"

	aNode isVariable ifTrue: [ ^ self imageQueryOf: aNode name ].
	aNode isMessage ifFalse: [ ^ nil ].
	(self imageQuerySelectors includes: aNode selector) ifTrue: [ ^ self imageQueryOf: aNode selector ].
	(self controlFlowSelectors includes: aNode selector) ifTrue: [
		^ aNode selector asString
		  -> ('{1} makes the declarations depend on a condition: they can be read but not changed' format: { aNode selector }) ].
	(self isSpecArgument: aNode receiver in: aMethodNode) ifFalse: [ ^ nil ].
	aNode selector = #includes: ifTrue: [ ^ 'includes:' -> 'includes: is not supported: declare a requires: in the other direction' ].
	aNode selector = #import: ifTrue: [ ^ 'import:' -> 'import: is not supported' ].
	^ self computedArgumentOf: aNode
]
