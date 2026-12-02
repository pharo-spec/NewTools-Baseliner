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

{ #category : 'printing' }
BslExpandProjectCopy >> description [

	^ 'Declare the copy ''{1}'' on its own, with the class and the repository of the project it copies' format: { project }
]

{ #category : 'applying' }
BslExpandProjectCopy >> editWith: aSourceEditor [
	"In each declaration of my project, remove copyFrom: and add to its block the properties of the source it does not set"

	(self copiesIn: aSourceEditor) do: [ :each |
		| node block messages texts last |
		node := aSourceEditor nodeOf: each.
		block := node arguments last.
		aSourceEditor
			replaceFrom: node keywordsPositions second
			to: node keywordsPositions third - 1
			in: each selector
			with: ''.
		messages := self specMessagesIn: block with: aSourceEditor.
		texts := self propertiesIn: aSourceEditor except: (messages collect: [ :message | message selector ] as: Set).
		texts ifNotEmpty: [
			last := block body statements ifEmpty: [ nil ] ifNotEmpty: [ :statements | statements last ].
			(last isNotNil and: [
				 messages includes: (last isCascade
					  ifTrue: [ last messages last ]
					  ifFalse: [ last ]) ])
				ifTrue: [
					aSourceEditor
						insert: (String streamContents: [ :stream |
							 texts do: [ :text |
								 stream
									 nextPutAll: '; ';
									 nextPutAll: text ] ])
						at: last stop + 1
						in: each selector ]
				ifFalse: [
					aSourceEditor
						appendStatement: (String streamContents: [ :stream |
							 stream
								 nextPutAll: aSourceEditor specName;
								 space.
							 texts do: [ :text | stream nextPutAll: text ] separatedBy: [ stream nextPutAll: '; ' ] ])
						to: block
						in: each selector ] ] ]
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
