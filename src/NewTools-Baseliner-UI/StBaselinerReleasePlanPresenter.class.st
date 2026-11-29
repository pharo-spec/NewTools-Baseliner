"
I show a `BslReleasePlan`: its numbered steps under the project they change, then its notes. I also show the report of a run, a `BslReleaseRunner`: I show the `text` of my model.

## Examples

```
StBaselinerReleasePlanPresenter exampleRecorded
```

## Usage

Opened by the ""Plan..."" button of `StBaselinerReleasePresenter` (`showPlan`), in a modal window, on the plan of the projects selected; by ""Release..."" (`releaseSelection`), on the plan to accept, then on the runner to show what was done (`showReport:`). I do not change: a new plan needs a new window.
"
Class {
	#name : 'StBaselinerReleasePlanPresenter',
	#superclass : 'SpPresenterWithModel',
	#instVars : [
		'planText'
	],
	#category : 'NewTools-Baseliner-UI',
	#package : 'NewTools-Baseliner-UI'
}

{ #category : 'examples' }
StBaselinerReleasePlanPresenter class >> exampleRecorded [
	"A plan as the release window shows it"

	<example>
	self instanceRecorded open
]

{ #category : 'instances' }
StBaselinerReleasePlanPresenter class >> instanceRecorded [
	"The plan releasing Clap from a recorded tree"

	<sampleInstance>
	^ self newApplication: SpApplication new model: BslReleasePlan instanceRecorded
]

{ #category : 'layout' }
StBaselinerReleasePlanPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  add: planText;
		  yourself
]

{ #category : 'initialization' }
StBaselinerReleasePlanPresenter >> initializePresenters [

	planText := self newText
		            beNotEditable;
		            yourself
]

{ #category : 'initialization' }
StBaselinerReleasePlanPresenter >> initializeWindow: aWindowPresenter [

	super initializeWindow: aWindowPresenter.
	aWindowPresenter initialExtent: 600 @ 450
]

{ #category : 'initialization' }
StBaselinerReleasePlanPresenter >> modelChanged [

	self model ifNotNil: [ :plan | planText text: plan text ]
]

{ #category : 'accessing - presenters' }
StBaselinerReleasePlanPresenter >> planText [

	^ planText
]
