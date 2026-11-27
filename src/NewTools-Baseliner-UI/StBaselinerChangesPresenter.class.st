"
I show changes to a baseline before they are made: a description, and a diff of the methods they change, their old sources on the left and the new ones on the right.

## Examples

```
StBaselinerChangesPresenter exampleAddRequirement
```

## Usage

`StBaselinerPresenter` creates me and opens me in a modal window: `previewAndApply:` fills me with `transformation:document:` (which signals `BslTransformationRefused` when the transformation does not apply), with Apply and Cancel buttons; `saveDocument` fills me with `description:changes:` and the unsaved changes of the document, with Save and Cancel buttons. I change nothing.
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
StBaselinerChangesPresenter >> description: aString changes: aCollectionOfChanges [
	"Show aString above the BslMethodChanges of aCollectionOfChanges, the methods one after the other"

	descriptionLabel label: aString.
	diff
		leftText: (self join: (aCollectionOfChanges collect: [ :each | each oldSource ]));
		rightText: (self join: (aCollectionOfChanges collect: [ :each | each newSource ]))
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
	"Show what aTransformation would change in aDocument. Signals BslTransformationRefused when it does not apply"

	self description: aTransformation description changes: (aTransformation changesIn: aDocument)
]
