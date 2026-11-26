"
I show what a transformation would change in a baseline, before it is applied: its description, and a diff of the methods it changes, their old sources on the left and the new ones on the right.

## Examples

```
StBaselinerChangesPresenter exampleAddRequirement
```

## Usage

`StBaselinerPresenter>>previewAndApply:` creates me, fills me with `transformation:document:` (which signals `BslTransformationRefused` when the transformation does not apply) and opens me in a modal window with Apply and Cancel buttons. I change nothing.
"
Class {
	#name : 'StBaselinerChangesPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'descriptionLabel',
		'diff'
	],
	#category : 'NewTools-Baseliner-UI',
	#package : 'NewTools-Baseliner-UI'
}

{ #category : 'examples' }
StBaselinerChangesPresenter class >> exampleAddRequirement [
	"The preview of a transformation adding a requirement to the demo baseline"

	<example>
	^ self instanceAddRequirement open
]

{ #category : 'instances' }
StBaselinerChangesPresenter class >> instanceAddRequirement [

	<sampleInstance>
	^ (self newApplication: SpApplication new)
		  transformation: BslAddRequirement instanceUiRequiresModel document: BslBaselineDocument instanceWithProblems;
		  yourself
]

{ #category : 'layout' }
StBaselinerChangesPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  spacing: 5;
		  add: descriptionLabel expand: false;
		  add: diff;
		  yourself
]

{ #category : 'accessing' }
StBaselinerChangesPresenter >> descriptionLabel [

	^ descriptionLabel
]

{ #category : 'accessing' }
StBaselinerChangesPresenter >> diff [

	^ diff
]

{ #category : 'initialization' }
StBaselinerChangesPresenter >> initializePresenters [

	descriptionLabel := self newLabel.
	diff := self newDiff
]

{ #category : 'initialization' }
StBaselinerChangesPresenter >> initializeWindow: aWindowPresenter [

	super initializeWindow: aWindowPresenter.
	aWindowPresenter
		title: 'Baseliner: preview';
		initialExtent: 900 @ 500
]

{ #category : 'private' }
StBaselinerChangesPresenter >> join: aCollectionOfSources [

	^ String cr , String cr join: aCollectionOfSources
]

{ #category : 'accessing' }
StBaselinerChangesPresenter >> transformation: aTransformation document: aDocument [
	"Show what aTransformation would change in aDocument, the methods one after the other. Signals BslTransformationRefused when it does not apply"

	| changes |
	changes := aTransformation changesIn: aDocument.
	descriptionLabel label: aTransformation description.
	diff
		leftText: (self join: (changes collect: [ :each | each oldSource ]));
		rightText: (self join: (changes collect: [ :each | each newSource ]))
]
