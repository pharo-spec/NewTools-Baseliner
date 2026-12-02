"
I declare a project with `project:with:`, the main form, instead of `baseline:with:`: its block starts with the `className:` of its baseline, then sends what it sent.

```
spec baseline: 'Bloc' with: [ spec repository: 'github://pharo-graphics/Bloc:v2.0.0/src' ]
```

becomes

```
spec project: 'Bloc' with: [
	spec
		className: 'BaselineOfBloc';
		repository: 'github://pharo-graphics/Bloc:v2.0.0/src' ]
```

Cleaning (`project:removingPath:` with true) also removes the source folder of a GitHub or GitLab repository, as `BslRemoveRepositoryPath` does: `github://pharo-graphics/Bloc:v2.0.0`.

## Examples

```
BslDeclareWithProject instanceBloc.
BslDeclareWithProject instanceCleaningBloc
```

## Design Rationale

- The whole declaration is replaced and formatted (`BslSourceEditor>>replaceFormatted:in:with:`): a comment inside its block is lost.
- The messages of the block go in one cascade after `className:` when every statement is a message to the spec; otherwise `className:` is a statement of its own, before the others.
- I remove the folder myself when cleaning, rather than combining with `BslRemoveRepositoryPath`: both would edit the same declaration.
- A `className:` already sent is kept, not added again.
- I refuse a project with no `baseline:with:` declaration.
"
Class {
	#name : 'BslDeclareWithProject',
	#superclass : 'BslTransformation',
	#instVars : [
		'project',
		'removingPath'
	],
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslDeclareWithProject class >> instanceBloc [

	<sampleInstance>
	^ self project: 'Bloc'
]

{ #category : 'instances' }
BslDeclareWithProject class >> instanceCleaningBloc [

	<sampleInstance>
	^ self project: 'Bloc' removingPath: true
]

{ #category : 'instance creation' }
BslDeclareWithProject class >> project: aProjectName [

	^ self project: aProjectName removingPath: false
]

{ #category : 'instance creation' }
BslDeclareWithProject class >> project: aProjectName removingPath: aBoolean [
	"Declare aProjectName with project:with:; when aBoolean, also remove the source folder of its GitHub or GitLab repository"

	^ self new
		  setProject: aProjectName removingPath: aBoolean;
		  yourself
]

{ #category : 'private' }
BslDeclareWithProject >> cascadeOf: messageTexts with: aSourceEditor [
	"A statement sending messageTexts, texts of messages without receiver, to the spec"

	^ String streamContents: [ :stream |
		  stream
			  nextPutAll: aSourceEditor specName;
			  space.
		  messageTexts do: [ :each | stream nextPutAll: each ] separatedBy: [ stream nextPutAll: '; ' ] ]
]

{ #category : 'applying' }
BslDeclareWithProject >> checkPreconditionsIn: aSourceEditor [

	(self declarationsIn: aSourceEditor) ifEmpty: [
		self refuse: ('''{1}'' is not declared with spec baseline: ''{1}'' with: [ ... ]' format: { project }) ]
]

{ #category : 'private' }
BslDeclareWithProject >> declarationTextOf: aNode in: aSelector with: aSourceEditor [
	"The text of the project:with: declaration replacing aNode, a baseline:with: declaration: one cascade when every statement of its block is a message to the spec, otherwise className: as a statement of its own before the others"

	| specName statements messageLists className body |
	specName := aSourceEditor specName.
	statements := aNode arguments last body statements.
	messageLists := statements collect: [ :each | self specMessagesOf: each with: aSourceEditor ].
	className := (messageLists anySatisfy: [ :each |
		              each isNotNil and: [ each anySatisfy: [ :message | message selector = #className: ] ] ])
		             ifTrue: [ #(  ) ]
		             ifFalse: [ { ('className: ' , ('BaselineOf' , project) printString) } ].
	body := (messageLists allSatisfy: [ :each | each isNotNil ])
		        ifTrue: [
			        self
				        cascadeOf: className , (messageLists flatCollect: [ :each | self textsOf: each in: aSelector with: aSourceEditor ])
				        with: aSourceEditor ]
		        ifFalse: [
			        '. ' join: (className collect: [ :each | self cascadeOf: { each } with: aSourceEditor ])
				        , (statements with: messageLists collect: [ :statement :messages |
					         messages
						         ifNil: [ aSourceEditor textOf: statement in: aSelector ]
						         ifNotNil: [ self cascadeOf: (self textsOf: messages in: aSelector with: aSourceEditor) with: aSourceEditor ] ]) ].
	^ '{1} project: {2} with: [ {3} ]' format: {
		  aNode receiver name.
		  (aSourceEditor textOf: aNode arguments first in: aSelector).
		  body }
]

{ #category : 'private' }
BslDeclareWithProject >> declarationsIn: aSourceEditor [

	^ (aSourceEditor declarationsNamed: project kind: #project) select: [ :each |
		  | node |
		  node := aSourceEditor nodeOf: each.
		  node selector = #baseline:with: and: [ node arguments last isBlock ] ]
]

{ #category : 'printing' }
BslDeclareWithProject >> description [

	^ removingPath
		  ifTrue: [
			  'Clean the declaration of ''{1}'': declare it with project:with: and remove the source folder of its repository' format:
				  { project } ]
		  ifFalse: [ 'Declare ''{1}'' with project:with: instead of baseline:with:' format: { project } ]
]

{ #category : 'applying' }
BslDeclareWithProject >> editWith: aSourceEditor [

	(self declarationsIn: aSourceEditor) do: [ :each |
		| node |
		node := aSourceEditor nodeOf: each.
		aSourceEditor
			replaceFormatted: node
			in: each selector
			with: (self declarationTextOf: node in: each selector with: aSourceEditor) ]
]

{ #category : 'accessing' }
BslDeclareWithProject >> isRemovingPath [

	^ removingPath
]

{ #category : 'private' }
BslDeclareWithProject >> messageTextOf: aMessage in: aSelector with: aSourceEditor [
	"The text of aMessage, sent to the spec, without its receiver; its repository without source folder when I clean"

	(removingPath and: [
		 aMessage selector = #repository: and: [
			 aMessage arguments first isLiteralNode and: [ aMessage arguments first value isString ] ] ]) ifTrue: [
			(BslRemoveRepositoryPath withoutPath: aMessage arguments first value) ifNotNil: [ :repository |
				^ 'repository: ' , repository printString ] ].
	^ (aSourceEditor sourceOf: aSelector) copyFrom: aMessage keywordsPositions first to: aMessage stop
]

{ #category : 'accessing' }
BslDeclareWithProject >> project [

	^ project
]

{ #category : 'initialization' }
BslDeclareWithProject >> setProject: aProjectName removingPath: aBoolean [

	project := aProjectName.
	removingPath := aBoolean
]

{ #category : 'private' }
BslDeclareWithProject >> specMessagesOf: aStatement with: aSourceEditor [
	"The messages aStatement sends to the spec, nil when it is not only messages to the spec"

	| messages |
	messages := aStatement isCascade
		            ifTrue: [ aStatement messages ]
		            ifFalse: [
			            aStatement isMessage
				            ifTrue: [ { aStatement } ]
				            ifFalse: [ ^ nil ] ].
	(messages allSatisfy: [ :each | each receiver isVariable and: [ each receiver name = aSourceEditor specName ] ]) ifFalse: [
		^ nil ].
	^ messages
]

{ #category : 'private' }
BslDeclareWithProject >> textsOf: messages in: aSelector with: aSourceEditor [

	^ messages collect: [ :each | self messageTextOf: each in: aSelector with: aSourceEditor ]
]
