"
I remove a name from every list of the owner naming it, in all its declarations. I refuse when no declaration of the owner names it.
"
Class {
	#name : 'BslRemoveMember',
	#superclass : 'BslMemberTransformation',
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'applying' }
BslRemoveMember >> checkPreconditionsIn: aSourceEditor [

	self checkOwnerIn: aSourceEditor.
	(self isMemberIn: aSourceEditor) ifFalse: [
		self refuse: ('''{1}'' does not name ''{2}''' format: {
			 owner.
			 member }) ]
]

{ #category : 'applying' }
BslRemoveMember >> editWith: aSourceEditor [
	"Remove the member from every declaration of the owner naming it"

	(self ownerDeclarationsIn: aSourceEditor) do: [ :declaration |
		(self listsOf: declaration in: aSourceEditor) do: [ :each |
			(((aSourceEditor namesIn: each) ifNil: [ #(  ) ]) includes: member) ifTrue: [
				aSourceEditor removeName: member fromList: each in: declaration selector ] ] ]
]
