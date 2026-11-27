"
I test the preview of a transformation: its description and its diff, without changing the document.
"
Class {
	#name : 'StBaselinerChangesPresenterTest',
	#superclass : 'BslBaselineTestCase',
	#instVars : [
		'presenter',
		'document'
	],
	#category : 'NewTools-Baseliner-UI-Tests',
	#package : 'NewTools-Baseliner-UI-Tests'
}

{ #category : 'running' }
StBaselinerChangesPresenterTest >> setUp [

	super setUp.
	document := self documentWithBaseline: 'spec package: ''Core'''.
	presenter := StBaselinerChangesPresenter newApplication: SpApplication new.
	presenter transformation: (BslAddPackage name: 'UI') document: document
]

{ #category : 'tests' }
StBaselinerChangesPresenterTest >> testDoesNotChangeTheDocument [

	self deny: document canUndo
]

{ #category : 'tests' }
StBaselinerChangesPresenterTest >> testShowsAnyChangesWithTheirDescription [

	| changes |
	changes := { BslMethodChange instanceAddRequirement }.
	presenter description: 'Save these changes' changes: changes.
	self assert: presenter descriptionLabel label equals: 'Save these changes'.
	self assert: presenter diff leftText equals: changes first oldSource.
	self assert: presenter diff rightText equals: changes first newSource
]

{ #category : 'tests' }
StBaselinerChangesPresenterTest >> testShowsTheDescription [

	self assert: presenter descriptionLabel label equals: 'Add the package ''UI'''
]

{ #category : 'tests' }
StBaselinerChangesPresenterTest >> testShowsTheOldAndTheNewSource [

	self assert: presenter diff leftText equals: (document sourceOf: #baseline:).
	self assert: presenter diff rightText equals: ((BslAddPackage name: 'UI') changesIn: document) first newSource
]
