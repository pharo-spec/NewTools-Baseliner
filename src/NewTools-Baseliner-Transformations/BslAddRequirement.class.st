"
I make a package require a name: added to the first `requires:` of the block of its declaration, or as a new `requires:` in that block, or with a new block when its declaration has none.

## Examples

```
BslAddRequirement instanceUiRequiresModel
```
"
Class {
	#name : 'BslAddRequirement',
	#superclass : 'BslAddMember',
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslAddRequirement class >> instanceUiRequiresModel [

	<sampleInstance>
	^ self package: 'Demo-UI' requirement: 'Demo-Model'
]

{ #category : 'instance creation' }
BslAddRequirement class >> package: aPackageName requirement: aName [

	^ self new
		  setOwner: aPackageName member: aName;
		  yourself
]

{ #category : 'applying' }
BslAddRequirement >> addMemberTo: aDeclarationNode in: aSelector with: aSourceEditor [
	"Add the requirement to the first requires: of the block of the declaration, adding a requires: or the block itself when there is none"

	| block lists |
	aDeclarationNode arguments size = 1 ifTrue: [
		^ aSourceEditor
			  replace: aDeclarationNode arguments first
			  in: aSelector
			  with:
			  (aSourceEditor textOf: aDeclarationNode arguments first in: aSelector) , ' with: [ ' , (self requiresIn: aSourceEditor)
			  , ' ]' ].
	block := aDeclarationNode arguments last.
	block isBlock ifFalse: [ self refuse: ('The declaration of ''{1}'' has no block to add a requirement to' format: { owner }) ].
	lists := aSourceEditor requirementListsOf: aDeclarationNode.
	lists ifEmpty: [ ^ aSourceEditor appendStatement: (self requiresIn: aSourceEditor) to: block in: aSelector ].
	aSourceEditor add: member toList: lists first in: aSelector
]

{ #category : 'printing' }
BslAddRequirement >> description [

	^ 'Make ''{1}'' require ''{2}''{3}' format: {
		  owner.
		  member.
		  (self forText: self attribute) }
]

{ #category : 'private' }
BslAddRequirement >> listsOf: aDeclaration in: aSourceEditor [

	^ aSourceEditor requirementListsOf: (aSourceEditor nodeOf: aDeclaration)
]

{ #category : 'applying' }
BslAddRequirement >> newDeclarationIn: aSourceEditor [

	^ '{1} package: {2} with: [ {3} ]' format: {
		  aSourceEditor specName.
		  owner printString.
		  (self requiresIn: aSourceEditor) }
]

{ #category : 'private' }
BslAddRequirement >> ownerKind [

	^ #package
]

{ #category : 'applying' }
BslAddRequirement >> requiresIn: aSourceEditor [

	^ '{1} requires: {2}' format: {
		  aSourceEditor specName.
		  (aSourceEditor literalArrayOf: { member }) }
]
