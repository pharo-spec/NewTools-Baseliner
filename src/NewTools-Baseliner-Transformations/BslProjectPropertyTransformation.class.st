"
I set a property of a project dependency, the argument of one message of the block of its declarations (`selector`): I change that message where it is, add it to the first declaration when there is none, and remove it when my subclass has no value (`hasValue`). I refuse a project that is not declared or whose declaration has no block. See `BslTransformation` for the rest.
"
Class {
	#name : 'BslProjectPropertyTransformation',
	#superclass : 'BslTransformation',
	#instVars : [
		'project',
		'value'
	],
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'private' }
BslProjectPropertyTransformation >> addPropertyTo: aBlockNode in: aSelector with: aSourceEditor [

	self hasValue ifFalse: [ ^ self ].
	aSourceEditor
		appendStatement: ('{1} {2} {3}' format: {
			 aSourceEditor specName.
			 self selector.
			 (self valueTextIn: aSourceEditor) })
		to: aBlockNode
		in: aSelector
]

{ #category : 'private' }
BslProjectPropertyTransformation >> blocksIn: aSourceEditor [
	"Associations from a selector to the block of each declaration of the project I edit (targetProjectIn:) in its method"

	| target |
	target := self targetProjectIn: aSourceEditor.
	^ (aSourceEditor declarationsNamed: target kind: #project) collect: [ :each |
		  | node |
		  node := aSourceEditor nodeOf: each.
		  node arguments last isBlock ifFalse: [ self refuse: ('The declaration of ''{1}'' has no block' format: { target }) ].
		  each selector -> node arguments last ]
]

{ #category : 'private' }
BslProjectPropertyTransformation >> change: aMessageNode in: aSelector with: aSourceEditor [
	"Set the argument of aMessageNode to my value, or remove it when I have none"

	self hasValue
		ifTrue: [ aSourceEditor replace: aMessageNode arguments first in: aSelector with: (self valueTextIn: aSourceEditor) ]
		ifFalse: [ aSourceEditor removeMessage: aMessageNode in: aSelector ]
]

{ #category : 'applying' }
BslProjectPropertyTransformation >> checkPreconditionsIn: aSourceEditor [

	(aSourceEditor declarationsNamed: project kind: #project) ifEmpty: [
		self refuse: ('''{1}'' is not a declared project' format: { project }) ]
]

{ #category : 'applying' }
BslProjectPropertyTransformation >> editWith: aSourceEditor [
	"Change the messages of my property in the blocks of the declarations of the project, or add one to the first block when there is none"

	| blocks messages |
	blocks := self blocksIn: aSourceEditor.
	messages := blocks flatCollect: [ :each |
		            each value allChildren
			            select: [ :node | node isMessage and: [ node selector = self selector ] ]
			            thenCollect: [ :node | each key -> node ] ].
	messages ifEmpty: [ ^ self addPropertyTo: blocks first value in: blocks first key with: aSourceEditor ].
	messages do: [ :each | self change: each value in: each key with: aSourceEditor ]
]

{ #category : 'applying' }
BslProjectPropertyTransformation >> hasValue [
	"Whether I set a value; otherwise I remove the property"

	^ true
]

{ #category : 'accessing' }
BslProjectPropertyTransformation >> project [

	^ project
]

{ #category : 'applying' }
BslProjectPropertyTransformation >> selector [
	"The message of the project spec that sets my property"

	self subclassResponsibility
]

{ #category : 'accessing' }
BslProjectPropertyTransformation >> setProject: aProjectName value: anObject [

	project := aProjectName.
	value := anObject
]

{ #category : 'private' }
BslProjectPropertyTransformation >> targetProjectIn: aSourceEditor [
	"The name of the project whose declarations I edit: my project, unless a subclass redirects it"

	^ project
]

{ #category : 'applying' }
BslProjectPropertyTransformation >> valueTextIn: aSourceEditor [

	self subclassResponsibility
]
