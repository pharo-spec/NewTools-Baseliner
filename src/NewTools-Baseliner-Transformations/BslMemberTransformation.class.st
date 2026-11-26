"
I add or remove a name in the lists of an owner: the requirements of a package, or the members of a group. My subclasses say which kind of owner (`ownerKind`) and where its lists are (`listsOf:in:`). See `BslTransformation` for the rest.
"
Class {
	#name : 'BslMemberTransformation',
	#superclass : 'BslTransformation',
	#instVars : [
		'owner',
		'member'
	],
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'private' }
BslMemberTransformation >> checkOwnerIn: aSourceEditor [

	(self ownerDeclarationsIn: aSourceEditor) ifEmpty: [
		self refuse: ('''{1}'' is not a declared {2}' format: {
			 owner.
			 self ownerKind }) ]
]

{ #category : 'private' }
BslMemberTransformation >> isMemberIn: aSourceEditor [

	^ (self ownerDeclarationsIn: aSourceEditor) anySatisfy: [ :each | (self membersOf: each in: aSourceEditor) includes: member ]
]

{ #category : 'private' }
BslMemberTransformation >> listsOf: aDeclaration in: aSourceEditor [
	"The list arguments of aDeclaration naming members of the owner"

	self subclassResponsibility
]

{ #category : 'accessing' }
BslMemberTransformation >> member [
	"The requirement or the group member I add or remove"

	^ member
]

{ #category : 'private' }
BslMemberTransformation >> membersOf: aDeclaration in: aSourceEditor [
	"The names the lists of aDeclaration hold, computed ones left out"

	^ (self listsOf: aDeclaration in: aSourceEditor) flatCollect: [ :each | (aSourceEditor namesIn: each) ifNil: [ #(  ) ] ]
]

{ #category : 'accessing' }
BslMemberTransformation >> owner [
	"The package whose requirements, or the group whose members, I change"

	^ owner
]

{ #category : 'private' }
BslMemberTransformation >> ownerDeclarationsIn: aSourceEditor [

	^ aSourceEditor declarationsNamed: owner kind: self ownerKind
]

{ #category : 'private' }
BslMemberTransformation >> ownerKind [
	"The kind of the owner: #package or #group"

	self subclassResponsibility
]

{ #category : 'accessing' }
BslMemberTransformation >> setOwner: aString member: anotherString [

	owner := aString.
	member := anotherString
]
