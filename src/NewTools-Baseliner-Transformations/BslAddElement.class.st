"
I add the declaration of an element, built by my subclass (`declarationIn:`), to the `for:` block of my attribute, `#common` unless set with `attribute:`. I refuse a name that is already declared, as a package, a group or a project. See `BslTransformation` for the rest.
"
Class {
	#name : 'BslAddElement',
	#superclass : 'BslTransformation',
	#instVars : [
		'name',
		'attribute'
	],
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instance creation' }
BslAddElement class >> name: aString [

	^ self new
		  setName: aString;
		  yourself
]

{ #category : 'accessing' }
BslAddElement >> attribute [
	"The attribute of the for:do: block I add my declaration to"

	^ attribute
]

{ #category : 'accessing' }
BslAddElement >> attribute: aSymbol [

	attribute := aSymbol
]

{ #category : 'applying' }
BslAddElement >> checkPreconditionsIn: aSourceEditor [

	name isEmptyOrNil ifTrue: [ self refuse: 'A name is needed' ].
	(aSourceEditor isDeclared: name) ifTrue: [ self refuse: ('''{1}'' is already declared' format: { name }) ]
]

{ #category : 'applying' }
BslAddElement >> declarationIn: aSourceEditor [
	"The statement declaring my element"

	self subclassResponsibility
]

{ #category : 'printing' }
BslAddElement >> description [

	^ 'Add the {1} ''{2}''{3}' format: {
		  self kind.
		  name.
		  (self forText: self attribute) }
]

{ #category : 'applying' }
BslAddElement >> editWith: aSourceEditor [

	aSourceEditor addDeclaration: (self declarationIn: aSourceEditor) for: self attribute
]

{ #category : 'printing' }
BslAddElement >> kind [
	"The kind of element I add: package, group or project"

	self subclassResponsibility
]

{ #category : 'accessing' }
BslAddElement >> name [

	^ name
]

{ #category : 'accessing' }
BslAddElement >> setName: aString [

	name := aString.
	attribute := #common
]
