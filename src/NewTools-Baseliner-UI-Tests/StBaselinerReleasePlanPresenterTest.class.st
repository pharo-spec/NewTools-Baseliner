"
I test `StBaselinerReleasePlanPresenter`: it shows the text of its plan, which cannot be edited.
"
Class {
	#name : 'StBaselinerReleasePlanPresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'plan',
		'presenter'
	],
	#category : 'NewTools-Baseliner-UI-Tests',
	#package : 'NewTools-Baseliner-UI-Tests'
}

{ #category : 'running' }
StBaselinerReleasePlanPresenterTest >> setUp [

	| tree |
	super setUp.
	tree := BslReleaseTree instanceRecorded.
	tree selectForRelease: (tree nodeNamed: 'Clap').
	plan := tree plan.
	presenter := StBaselinerReleasePlanPresenter newApplication: SpApplication new model: plan
]

{ #category : 'tests' }
StBaselinerReleasePlanPresenterTest >> testShowsThePlan [

	self assert: presenter planText text equals: plan text
]

{ #category : 'tests' }
StBaselinerReleasePlanPresenterTest >> testThePlanCannotBeEdited [

	self deny: presenter planText isEditable
]
