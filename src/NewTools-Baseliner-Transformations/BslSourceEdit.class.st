"
I am one text edit of a method of a baseline: the characters of an interval of its source replaced by a text. An empty interval (stop = start - 1) inserts the text before start.

`BslSourceEditor` creates me (`replaceFrom:to:in:with:`, `insert:at:in:`), drops the edits another one `covers:`, and applies me with `applyTo:`, from the end of the source so that the positions of the others stay valid.

## Examples

```
BslSourceEdit instanceInsertion.
BslSourceEdit instanceReplacement
```

## Usage

Instances are immutable values: they compare by selector, start, stop and text.
"
Class {
	#name : 'BslSourceEdit',
	#superclass : 'Object',
	#instVars : [
		'selector',
		'interval',
		'text'
	],
	#category : 'NewTools-Baseliner-Transformations-Editing',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Editing'
}

{ #category : 'instances' }
BslSourceEdit class >> instanceInsertion [

	<sampleInstance>
	^ self selector: #baseline: insert: ' ''Demo-Model''' at: 10
]

{ #category : 'instances' }
BslSourceEdit class >> instanceReplacement [

	<sampleInstance>
	^ self selector: #baseline: interval: (10 to: 20) text: '''Demo-Kernel'''
]

{ #category : 'instance creation' }
BslSourceEdit class >> selector: aSelector insert: aString at: aPosition [
	"An edit inserting aString before the character at aPosition"

	^ self selector: aSelector interval: (aPosition to: aPosition - 1) text: aString
]

{ #category : 'instance creation' }
BslSourceEdit class >> selector: aSelector interval: anInterval text: aString [

	^ self new
		  setSelector: aSelector interval: anInterval text: aString;
		  yourself
]

{ #category : 'comparing' }
BslSourceEdit >> = anObject [

	^ self class = anObject class and: [
		  selector = anObject selector and: [
			  self start = anObject start and: [ self stop = anObject stop and: [ text = anObject text ] ] ] ]
]

{ #category : 'applying' }
BslSourceEdit >> applyTo: aString [
	"aString, the source of my method, with my interval replaced by my text"

	^ (aString copyFrom: 1 to: self start - 1) , text , (aString copyFrom: self stop + 1 to: aString size)
]

{ #category : 'testing' }
BslSourceEdit >> covers: anEdit [
	"Whether anEdit, of the same method, lies inside the characters I remove or replace, so that applying me makes it pointless"

	^ self ~= anEdit and: [
		  selector = anEdit selector and: [
			  self start <= self stop and: [
				  self start <= anEdit start and: [ anEdit start <= self stop and: [ anEdit stop <= self stop ] ] ] ] ]
]

{ #category : 'comparing' }
BslSourceEdit >> hash [

	^ (selector hash bitXor: self start hash) bitXor: text hash
]

{ #category : 'accessing' }
BslSourceEdit >> interval [
	"The characters I replace; empty (stop = start - 1) for an insertion before start"

	^ interval
]

{ #category : 'accessing' }
BslSourceEdit >> selector [

	^ selector
]

{ #category : 'accessing' }
BslSourceEdit >> setSelector: aSelector interval: anInterval text: aString [

	selector := aSelector.
	interval := anInterval.
	text := aString
]

{ #category : 'accessing' }
BslSourceEdit >> start [

	^ interval first
]

{ #category : 'accessing' }
BslSourceEdit >> stop [

	^ interval last
]

{ #category : 'accessing' }
BslSourceEdit >> text [
	"What replaces my interval"

	^ text
]
