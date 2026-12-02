"
I turn a copy of a project (`project:copyFrom:with:`) into a project declared on its own: it keeps its name and its block, and takes from the project it copies the properties it does not set itself, its baseline class (`className:`) and its repository first.

```
spec project: 'OrderPreservingDictionary Tests' copyFrom: 'OrderPreservingDictionary' with: [ spec loads: #('Tests') ]
```

becomes, when `OrderPreservingDictionary` is declared with `spec baseline: 'OrderPreservingDictionary' with: [ spec repository: 'github://pharo-contributions/OrderPreservingDictionary:v1.6.x/src' ]`:

```
spec project: 'OrderPreservingDictionary Tests' with: [ spec loads: #('Tests'); className: 'BaselineOfOrderPreservingDictionary'; repository: 'github://pharo-contributions/OrderPreservingDictionary:v1.6.x/src' ]
```

## Examples

```
BslExpandProjectCopy instanceOrderPreservingDictionaryTests
```

## Design Rationale

- The name is kept, so the requirements naming the copy still hold; `className:` says which baseline it loads, since its name is not that of a `BaselineOf` class. The source declared with `baseline: 'X'` gives `BaselineOfX`.
- The properties are added to the last statement of the block as a cascade when it is a message to the spec, as a new statement otherwise.
- I refuse a project that is not only declared as a copy, a source declared more than once or itself a copy (expand it first), and a source with no block.
- From then on the copy no longer follows the repository of its source: a new version of one is not given to the other.
"
Class {
	#name : 'BslExpandProjectCopy',
	#superclass : 'BslTransformation',
	#instVars : [
		'project'
	],
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslExpandProjectCopy class >> instanceOrderPreservingDictionaryTests [

	<sampleInstance>
	^ self project: 'OrderPreservingDictionary Tests'
]

{ #category : 'instance creation' }
BslExpandProjectCopy class >> project: aProjectName [
	"Turn the copy aProjectName into a project declared on its own"

	^ self new
		  setProject: aProjectName;
		  yourself
]

{ #category : 'applying' }
BslExpandProjectCopy >> checkPreconditionsIn: aSourceEditor [

	self sourceIn: aSourceEditor
]

{ #category : 'private' }
BslExpandProjectCopy >> copiesIn: aSourceEditor [
	"The declarations of my project, all copies of one project"

	| copies |
	copies := aSourceEditor declarationsNamed: project kind: #project.
	copies ifEmpty: [ self refuse: ('''{1}'' is not a declared project' format: { project }) ].
	(copies allSatisfy: [ :each | each copySource isNotNil ]) ifFalse: [
		self refuse: ('''{1}'' is not declared only as a copy' format: { project }) ].
	(copies collect: [ :each | each copySource ] as: Set) size = 1 ifFalse: [
		self refuse: ('''{1}'' copies several projects' format: { project }) ].
	^ copies
]

{ #category : 'private' }
BslExpandProjectCopy >> declarationTextOf: aNode in: aSelector with: aSourceEditor [
	"The text of the project:with: declaration replacing aNode, a project:copyFrom:with: declaration: its statements, the last one a message to the spec extended into a cascade with the properties of the source, otherwise followed by a statement setting them"

	| block messages texts statements last specName |
	specName := aSourceEditor specName.
	block := aNode arguments last.
	messages := self specMessagesIn: block with: aSourceEditor.
	texts := self propertiesIn: aSourceEditor except: (messages collect: [ :message | message selector ] as: Set).
	statements := (block body statements collect: [ :statement | aSourceEditor textOf: statement in: aSelector ]) asOrderedCollection.
	texts ifNotEmpty: [
		last := block body statements ifEmpty: [ nil ] ifNotEmpty: [ :all | all last ].
		(last isNotNil and: [
			 messages includes: (last isCascade
				  ifTrue: [ last messages last ]
				  ifFalse: [ last ]) ])
			ifTrue: [ statements addLast: statements removeLast , '; ' , ('; ' join: texts) ]
			ifFalse: [ statements addLast: specName , ' ' , ('; ' join: texts) ] ].
	^ '{1} project: {2} with: [ {3} ]' format: {
		  aNode receiver name.
		  (aSourceEditor textOf: aNode arguments first in: aSelector).
		  ('. ' join: statements) }
]

{ #category : 'printing' }
BslExpandProjectCopy >> description [

	^ 'Declare the copy ''{1}'' on its own, with the class and the repository of the project it copies' format: { project }
]

{ #category : 'applying' }
BslExpandProjectCopy >> editWith: aSourceEditor [
	"Replace each declaration of my project by a project:with: declaration, the properties of the source it does not set added to its block, formatted and indented as the line it replaces"

	(self copiesIn: aSourceEditor) do: [ :each |
		| node |
		node := aSourceEditor nodeOf: each.
		aSourceEditor replace: node in: each selector with: (self
			 formatted: (self declarationTextOf: node in: each selector with: aSourceEditor)
			 at: node start
			 in: each selector
			 with: aSourceEditor) ]
]

{ #category : 'private' }
BslExpandProjectCopy >> formatted: aString at: aPosition in: aSelector with: aSourceEditor [
	"aString, an expression, formatted by the formatter of Pharo, its lines after the first indented as the line of aPosition, with the line ending of the method"

	| indentation newline lines |
	indentation := aSourceEditor indentationAt: aPosition in: aSelector.
	newline := aSourceEditor newlineIn: aSelector.
	lines := (OCParser parseExpression: aString) formattedCode lines.
	^ String streamContents: [ :stream |
		  stream nextPutAll: lines first.
		  lines allButFirst do: [ :line |
			  stream
				  nextPutAll: newline;
				  nextPutAll: indentation;
				  nextPutAll: line ] ]
]

{ #category : 'accessing' }
BslExpandProjectCopy >> project [

	^ project
]

{ #category : 'private' }
BslExpandProjectCopy >> propertiesIn: aSourceEditor except: selectors [
	"The texts of the messages, without receiver, that the source gives my copy: its className: (BaselineOf<name> for a baseline:) and the messages of its block, except those of selectors"

	| source node texts |
	source := self sourceIn: aSourceEditor.
	node := aSourceEditor nodeOf: source.
	texts := OrderedCollection new.
	(node selector = #baseline:with: and: [ (selectors includes: #className:) not ]) ifTrue: [
		texts add: 'className: ' , ('BaselineOf' , source name) printString ].
	(self specMessagesIn: node arguments last with: aSourceEditor) do: [ :each |
		(selectors includes: each selector) ifFalse: [
			texts add: ((aSourceEditor sourceOf: source selector) copyFrom: each keywordsPositions first to: each stop) ] ].
	^ texts
]

{ #category : 'initialization' }
BslExpandProjectCopy >> setProject: aProjectName [

	project := aProjectName
]

{ #category : 'private' }
BslExpandProjectCopy >> sourceIn: aSourceEditor [
	"The one declaration of the project my project copies"

	| name sources |
	name := (self copiesIn: aSourceEditor) first copySource.
	sources := aSourceEditor declarationsNamed: name kind: #project.
	sources size = 1 ifFalse: [
		self refuse: ('''{1}'', copied by ''{2}'', is not declared exactly once' format: {
			 name.
			 project }) ].
	sources first copySource ifNotNil: [ self refuse: ('''{1}'' is itself a copy: declare it on its own first' format: { name }) ].
	(aSourceEditor nodeOf: sources first) arguments last isBlock ifFalse: [
		self refuse: ('The declaration of ''{1}'' has no block' format: { name }) ].
	^ sources first
]

{ #category : 'private' }
BslExpandProjectCopy >> specMessagesIn: aBlockNode with: aSourceEditor [
	"The messages sent to the spec by the statements of aBlockNode, cascades included"

	^ aBlockNode body statements flatCollect: [ :each |
		  | messages |
		  messages := each isCascade
			              ifTrue: [ each messages ]
			              ifFalse: [
				              each isMessage
					              ifTrue: [ { each } ]
					              ifFalse: [ #(  ) ] ].
		  messages select: [ :message | message receiver isVariable and: [ message receiver name = aSourceEditor specName ] ] ]
]
