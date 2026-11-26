"
I am the change a transformation makes to one method of a baseline: its selector, its source before and its source after.

`BslSourceEditor>>changes` creates me, so `BslTransformation>>changesIn:` answers me; `BslBaselineDocument>>apply:` takes my new source, `StBaselinerChangesPresenter` shows both sources in a diff, and `StBaselinerPresenter` shows the changed method.

## Examples

```
BslMethodChange instanceAddRequirement
```

## Usage

Instances are immutable.
"
Class {
	#name : 'BslMethodChange',
	#superclass : 'Object',
	#instVars : [
		'selector',
		'oldSource',
		'newSource'
	],
	#category : 'NewTools-Baseliner-Transformations-Editing',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Editing'
}

{ #category : 'instances' }
BslMethodChange class >> instanceAddRequirement [
	"The change of the baseline method of the demo baseline when Demo-UI requires Demo-Model"

	<sampleInstance>
	| change |
	change := (BslAddRequirement instanceUiRequiresModel changesIn: BslBaselineDocument instanceWithProblems) first.
	^ self selector: change selector oldSource: change oldSource newSource: change newSource
]

{ #category : 'instance creation' }
BslMethodChange class >> selector: aSelector oldSource: aString newSource: anotherString [

	^ self new
		  setSelector: aSelector oldSource: aString newSource: anotherString;
		  yourself
]

{ #category : 'accessing' }
BslMethodChange >> newSource [

	^ newSource
]

{ #category : 'accessing' }
BslMethodChange >> oldSource [

	^ oldSource
]

{ #category : 'accessing' }
BslMethodChange >> selector [

	^ selector
]

{ #category : 'accessing' }
BslMethodChange >> setSelector: aSelector oldSource: aString newSource: anotherString [

	selector := aSelector.
	oldSource := aString.
	newSource := anotherString
]
