"
I remove an element of my subclass's kind: every declaration of it, and its name from every list naming it (requirements, group members, `includes:`). A requirement left empty goes away with its message, and with the block of the package when nothing else is in it. I refuse a name that is not declared with my kind. See `BslTransformation` for the rest.
"
Class {
	#name : 'BslRemoveElement',
	#superclass : 'BslTransformation',
	#instVars : [
		'name'
	],
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instance creation' }
BslRemoveElement class >> name: aString [

	^ self new
		  setName: aString;
		  yourself
]

{ #category : 'applying' }
BslRemoveElement >> checkPreconditionsIn: aSourceEditor [

	(aSourceEditor declarationsNamed: name kind: self kind) ifEmpty: [
		self refuse: ('''{1}'' is not a declared {2}' format: {
			 name.
			 self kind }) ]
]

{ #category : 'printing' }
BslRemoveElement >> description [

	^ 'Remove the {1} ''{2}'' and its uses' format: {
		  self kind.
		  name }
]

{ #category : 'applying' }
BslRemoveElement >> editWith: aSourceEditor [
	"Remove every declaration of my element, and its name from every list naming it"

	(aSourceEditor declarationsNamed: name) do: [ :each |
		aSourceEditor removeMessage: (aSourceEditor nodeOf: each) in: each selector ].
	(aSourceEditor listsNaming: name) do: [ :each | aSourceEditor removeName: name fromList: each value in: each key ]
]

{ #category : 'printing' }
BslRemoveElement >> kind [
	"The kind of element I remove: #package, #group or #project"

	self subclassResponsibility
]

{ #category : 'accessing' }
BslRemoveElement >> name [

	^ name
]

{ #category : 'accessing' }
BslRemoveElement >> setName: aString [

	name := aString
]
