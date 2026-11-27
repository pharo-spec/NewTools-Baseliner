"
I am the change of one method of a baseline: its selector, its source before and its source after.

## Examples

```
BslMethodChange instanceAddRequirement
```

## Usage

1. `BslSourceEditor>>changes` creates me for a transformation, so `BslTransformation>>changesIn:` answers me; `BslBaselineDocument>>apply:` takes my new source, and `StBaselinerPresenter` shows the changed method.
2. `BslBaselineDocument>>unsavedChanges` creates me for each method changed since the document was read or saved; `BslOrigin>>save:of:` writes my new source after checking that the method is still my old source.
3. `StBaselinerChangesPresenter` shows both sources in a diff, before applying a transformation or saving.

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
	#category : 'NewTools-Baseliner-Core',
	#package : 'NewTools-Baseliner-Core'
}

{ #category : 'instances' }
BslMethodChange class >> instanceAddRequirement [
	"The change of a baseline method when the package UI requires Model"

	<sampleInstance>
	^ self
		  selector: #baseline:
		  oldSource: 'baseline: spec

	<baseline>
	spec package: ''UI'' with: [ spec requires: #( ''Core'' ) ]'
		  newSource: 'baseline: spec

	<baseline>
	spec package: ''UI'' with: [ spec requires: #( ''Core'' ''Model'' ) ]'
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
