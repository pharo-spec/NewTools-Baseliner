"
I remove a pre or post load doit (`spec preLoadDoIt: #selector`, `spec postLoadDoIt: #selector`) of a package, of a project, or of the baseline itself: the fix of a doit naming a method the baseline does not have (`BslMissingDoItCheck`), when the hook is not needed.

## Examples

```
BslRemoveLoadDoIt instanceRegisterTools
```

## Design Rationale

- I remove the doit only where it belongs to my element: in the blocks of the declarations of the package or project, or, for the baseline itself (an element declared nowhere: its class name), outside every declaration. The same selector used as the doit of another element stays.
- In a declaration, the block goes with its last message (`BslSourceEditor>>removeDeclarationMessage:in:`), so `spec package: 'UI' with: [ spec postLoadDoIt: #registerTools ]` becomes `spec package: 'UI'`. A doit of the baseline is in a `for:` block, which stays even when empty.

## Usage

1. Created by `BslMissingDoItCheck` as the fix of a `#missingDoIt` finding (`moment:doIt:of:`); `pre:of:` and `post:of:` for the rest. The Baseliner reads my `doIt`, `moment` and `element` to offer also to define the missing method (`StBaselinerPresenter>>defineMethodActionsFor:`).
2. Previewed and applied as every `BslTransformation`.
"
Class {
	#name : 'BslRemoveLoadDoIt',
	#superclass : 'BslTransformation',
	#instVars : [
		'moment',
		'doIt',
		'element'
	],
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslRemoveLoadDoIt class >> instanceRegisterTools [

	<sampleInstance>
	^ self post: #registerTools of: 'Demo-UI'
]

{ #category : 'instance creation' }
BslRemoveLoadDoIt class >> moment: aString doIt: aSelector of: anElementName [
	"Remove the doit aSelector run at aString ('pre' or 'post' load) of the package or project anElementName, or of the baseline when anElementName is its class name"

	^ self new
		  setMoment: aString doIt: aSelector element: anElementName;
		  yourself
]

{ #category : 'instance creation' }
BslRemoveLoadDoIt class >> post: aSelector of: anElementName [
	"Remove the post load doit aSelector of the package or project anElementName, or of the baseline when anElementName is its class name"

	^ self moment: 'post' doIt: aSelector of: anElementName
]

{ #category : 'instance creation' }
BslRemoveLoadDoIt class >> pre: aSelector of: anElementName [
	"Remove the pre load doit aSelector of the package or project anElementName, or of the baseline when anElementName is its class name"

	^ self moment: 'pre' doIt: aSelector of: anElementName
]

{ #category : 'applying' }
BslRemoveLoadDoIt >> checkPreconditionsIn: aSourceEditor [

	(self doItMessagesIn: aSourceEditor) ifEmpty: [
		self refuse: ('''{1}'' has no {2} load doit #{3}' format: {
			 element.
			 moment.
			 doIt }) ]
]

{ #category : 'printing' }
BslRemoveLoadDoIt >> description [

	^ 'Remove the {1} load doit #{2} of ''{3}''' format: {
		  moment.
		  doIt.
		  element }
]

{ #category : 'accessing' }
BslRemoveLoadDoIt >> doIt [
	"The selector of the method Metacello would send"

	^ doIt
]

{ #category : 'applying' }
BslRemoveLoadDoIt >> doItMessagesIn: aSourceEditor [
	"Associations from a selector to each message of its method setting my doit: in the blocks of the declarations of my element, or, for the baseline itself (an element declared nowhere), outside the declarations"

	| declarations |
	declarations := aSourceEditor declarationsNamed: element.
	declarations ifEmpty: [ ^ self doItMessagesOutsideDeclarationsIn: aSourceEditor ].
	^ declarations flatCollect: [ :each |
		  (aSourceEditor nodeOf: each) arguments last allChildren
			  select: [ :node | self isDoItMessage: node ]
			  thenCollect: [ :node | each selector -> node ] ]
]

{ #category : 'applying' }
BslRemoveLoadDoIt >> doItMessagesOutsideDeclarationsIn: aSourceEditor [
	"Associations from a selector to each message setting my doit that is not in a declaration: a doit of the baseline itself"

	^ aSourceEditor declarationMethods flatCollect: [ :selector |
		  (aSourceEditor methodNodeOf: selector) allChildren
			  select: [ :node | (self isDoItMessage: node) and: [ (self is: node inADeclarationOf: selector in: aSourceEditor) not ] ]
			  thenCollect: [ :node | selector -> node ] ]
]

{ #category : 'applying' }
BslRemoveLoadDoIt >> editWith: aSourceEditor [
	"Remove the messages setting my doit. In the declaration of a package or a project, its block goes with the last one; a doit of the baseline itself is in a for: block, which stays"

	| inDeclarations |
	inDeclarations := (aSourceEditor declarationsNamed: element) isNotEmpty.
	(self doItMessagesIn: aSourceEditor) do: [ :each |
		inDeclarations
			ifTrue: [ aSourceEditor removeDeclarationMessage: each value in: each key ]
			ifFalse: [ aSourceEditor removeMessage: each value in: each key ] ]
]

{ #category : 'accessing' }
BslRemoveLoadDoIt >> element [
	"The name of the package or project whose doit I remove, or the name of the baseline class for a doit of the baseline itself"

	^ element
]

{ #category : 'applying' }
BslRemoveLoadDoIt >> is: aNode inADeclarationOf: aSelector in: aSourceEditor [

	^ aSourceEditor document declarations anySatisfy: [ :each |
		  each selector = aSelector and: [ each node start <= aNode start and: [ aNode stop <= each node stop ] ] ]
]

{ #category : 'applying' }
BslRemoveLoadDoIt >> isDoItMessage: aNode [
	"Whether aNode sends my moment's doit message (preLoadDoIt: or postLoadDoIt:) with my doit as a literal"

	^ aNode isMessage and: [
		  aNode selector = (moment , 'LoadDoIt:') asSymbol and: [
			  aNode arguments first isLiteralNode and: [ aNode arguments first value = doIt ] ] ]
]

{ #category : 'accessing' }
BslRemoveLoadDoIt >> moment [
	"'pre' or 'post': before or after the load"

	^ moment
]

{ #category : 'initialization' }
BslRemoveLoadDoIt >> setMoment: aString doIt: aSelector element: anElementName [

	moment := aString.
	doIt := aSelector asSymbol.
	element := anElementName
]
