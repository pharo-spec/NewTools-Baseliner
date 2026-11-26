"
I am a place in the source of a baseline: a method selector and a character interval in its source.

`BslDeclaration>>location` and the checks of the validator create me, so that a `BslFinding` can point at the code it is about; `textIn:` answers the text I cover in a `BslBaselineDocument`.

## Examples

```
BslSourceLocation exampleDeclarationTexts
```

## Design Rationale

- I hold a selector and an interval, not a parse tree node: a finding outlives the parse tree it was made from, and the editor needs only the method and the interval to highlight.
- For a message, I start at its first keyword (`package: 'A'`), not at its receiver (`spec`), so that the highlighted text is the declaration itself.

## Usage

Instances are immutable value objects: they compare by selector and interval.

"
Class {
	#name : 'BslSourceLocation',
	#superclass : 'Object',
	#instVars : [
		'selector',
		'interval'
	],
	#category : 'NewTools-Baseliner-Core',
	#package : 'NewTools-Baseliner-Core'
}

{ #category : 'examples' }
BslSourceLocation class >> exampleDeclarationTexts [
	"The source text each declaration of a small baseline points at"

	<example>
	| document |
	document := BslBaselineDocument instanceWithProblems.
	^ (document declarations collect: [ :each | each location textIn: document ]) inspect
]

{ #category : 'instances' }
BslSourceLocation class >> instanceInBaselineMethod [

	<sampleInstance>
	^ self selector: #baseline: interval: (42 to: 60)
]

{ #category : 'instance creation' }
BslSourceLocation class >> selector: aSelector interval: anInterval [

	^ self new
		  setSelector: aSelector interval: anInterval;
		  yourself
]

{ #category : 'instance creation' }
BslSourceLocation class >> selector: aSelector node: aNode [
	"The location of aNode in the method aSelector. For a message, from its first keyword: in a cascade, its receiver is written once, before the first message"

	| start |
	start := aNode isMessage
		         ifTrue: [ aNode keywordsPositions first ]
		         ifFalse: [ aNode start ].
	^ self selector: aSelector interval: (start to: aNode stop)
]

{ #category : 'comparing' }
BslSourceLocation >> = anObject [

	self == anObject ifTrue: [ ^ true ].
	self class = anObject class ifFalse: [ ^ false ].
	^ selector = anObject selector and: [ interval = anObject interval ]
]

{ #category : 'comparing' }
BslSourceLocation >> hash [

	^ selector hash bitXor: interval hash
]

{ #category : 'accessing' }
BslSourceLocation >> interval [

	^ interval
]

{ #category : 'printing' }
BslSourceLocation >> printOn: aStream [

	aStream
		nextPutAll: selector;
		nextPutAll: ' [';
		print: interval first;
		nextPutAll: '..';
		print: interval last;
		nextPut: $]
]

{ #category : 'accessing' }
BslSourceLocation >> selector [

	^ selector
]

{ #category : 'accessing' }
BslSourceLocation >> setSelector: aSelector interval: anInterval [

	selector := aSelector.
	interval := anInterval
]

{ #category : 'accessing' }
BslSourceLocation >> textIn: aDocument [
	"The source text I designate in aDocument"

	^ (aDocument sourceOf: selector) copyFrom: interval first to: interval last
]
