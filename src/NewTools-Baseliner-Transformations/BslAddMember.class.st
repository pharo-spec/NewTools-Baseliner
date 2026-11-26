"
I add a name to a list of the owner declared in the block of my attribute (`#common` unless set with `attribute:`), or declare the owner again in that block with that name only, as Metacello merges the declarations of an element. I refuse an owner that names itself or already names the member.
"
Class {
	#name : 'BslAddMember',
	#superclass : 'BslMemberTransformation',
	#instVars : [
		'attribute'
	],
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'applying' }
BslAddMember >> addMemberTo: aDeclarationNode in: aSelector with: aSourceEditor [

	self subclassResponsibility
]

{ #category : 'accessing' }
BslAddMember >> attribute [
	"The attribute of the for:do: block whose declaration of the owner gets the member"

	^ attribute ifNil: [ #common ]
]

{ #category : 'accessing' }
BslAddMember >> attribute: aSymbol [

	attribute := aSymbol
]

{ #category : 'applying' }
BslAddMember >> checkPreconditionsIn: aSourceEditor [

	self checkOwnerIn: aSourceEditor.
	member = owner ifTrue: [ self refuse: ('''{1}'' cannot name itself' format: { owner }) ].
	(self isMemberIn: aSourceEditor) ifTrue: [
		self refuse: ('''{1}'' already names ''{2}''' format: {
			 owner.
			 member }) ]
]

{ #category : 'applying' }
BslAddMember >> editWith: aSourceEditor [
	"Add the member to the declaration of the owner in the block of my attribute, or declare the owner again there with the member"

	| target |
	target := (self ownerDeclarationsIn: aSourceEditor)
		          detect: [ :each | self isDeclaration: each forAttributeIn: aSourceEditor ]
		          ifNone: [ ^ aSourceEditor addDeclaration: (self newDeclarationIn: aSourceEditor) for: self attribute ].
	self addMemberTo: (aSourceEditor nodeOf: target) in: target selector with: aSourceEditor
]

{ #category : 'applying' }
BslAddMember >> isDeclaration: aDeclaration forAttributeIn: aSourceEditor [
	"Whether aDeclaration is in the for: block of my attribute only, or, for #common, in no for: block"

	^ aDeclaration attributeLevels = { { self attribute } } or: [
		  self attribute = #common and: [ aDeclaration attributeLevels isEmpty ] ]
]

{ #category : 'applying' }
BslAddMember >> newDeclarationIn: aSourceEditor [
	"A declaration of the owner with the member only"

	self subclassResponsibility
]
