"
I test how a document applies transformations and undoes them, and how a transformation previews its changes without applying them.
"
Class {
	#name : 'BslDocumentHistoryTest',
	#superclass : 'BslTransformationTestCase',
	#category : 'NewTools-Baseliner-Transformations-Tests',
	#package : 'NewTools-Baseliner-Transformations-Tests'
}

{ #category : 'tests' }
BslDocumentHistoryTest >> testAppliedTransformations [

	| add require |
	add := BslAddPackage name: 'Model'.
	require := BslAddRequirement package: 'UI' requirement: 'Model'.
	document
		apply: add;
		apply: require.
	self assert: document appliedTransformations asArray equals: { add. require }
]

{ #category : 'tests' }
BslDocumentHistoryTest >> testCanUndo [

	self deny: document canUndo.
	document apply: (BslAddPackage name: 'Model').
	self assert: document canUndo.
	document undo.
	self deny: document canUndo
]

{ #category : 'tests' }
BslDocumentHistoryTest >> testChangesInAHelperMethod [

	| changes |
	document := self documentWithMethods: { 'baseline: spec

	<baseline>
	spec for: #common do: [
		self projectsIn: spec.
		spec package: ''Core'' with: [ spec requires: #( ''Clap'' ) ] ]'. 'projectsIn: spec

	spec baseline: ''Clap'' with: [ spec repository: ''github://o/clap:v1.0.0/src'' ]' }.
	changes := (BslSetProjectRepository project: 'Clap' repository: 'github://o/clap:v1.1.0/src') changesIn: document.
	self assert: (changes collect: [ :each | each selector ]) asArray equals: #( #projectsIn: )
]

{ #category : 'tests' }
BslDocumentHistoryTest >> testChangesPreviewWithoutApplying [

	| original changes |
	original := self baselineSource.
	changes := (BslAddPackage name: 'Model') changesIn: document.
	self assert: changes size equals: 1.
	self assert: changes first selector equals: #baseline:.
	self assert: changes first oldSource equals: original.
	self assert: changes first newSource equals: (self sourceDeclaring: self fixtureLines allButLast , #( '	group: ''default'' with: #( ''Base'' ''UI'' ).' 'spec package: ''Model''' )).
	self assert: self baselineSource equals: original
]

{ #category : 'tests' }
BslDocumentHistoryTest >> testDescriptions [

	self assert: (BslAddRequirement package: 'UI' requirement: 'Model') description equals: 'Make ''UI'' require ''Model'''.
	self assert: ((BslAddPackage name: 'Model') attribute: #gemstone) description equals: 'Add the package ''Model'' for #gemstone'.
	self assert: (BslRemoveGroup name: 'Base') description equals: 'Remove the group ''Base'' and its uses'
]

{ #category : 'tests' }
BslDocumentHistoryTest >> testUndoGivesBackThePreviousSource [

	| afterFirst |
	document apply: (BslAddPackage name: 'Model').
	afterFirst := self baselineSource.
	document apply: (BslAddRequirement package: 'UI' requirement: 'Model').
	document undo.
	self assert: self baselineSource equals: afterFirst
]

{ #category : 'tests' }
BslDocumentHistoryTest >> testUndoReadsThePreviousSource [

	document apply: (BslAddPackage name: 'Model').
	document versionFor: BslProfile current.
	document undo.
	self assert: ((document versionFor: BslProfile current) packageNamed: 'Model' ifAbsent: [ nil ]) isNil
]

{ #category : 'tests' }
BslDocumentHistoryTest >> testUndoWithNothingToUndoChangesNothing [

	| original |
	original := self baselineSource.
	document undo.
	self assert: self baselineSource equals: original
]
