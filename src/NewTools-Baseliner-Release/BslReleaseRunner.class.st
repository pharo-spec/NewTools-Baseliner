"
I run a `BslReleasePlan`: I make its steps in order through a repository access, and stop at the first that fails. I then tell what was done, the step that failed and why, and what was not done (`text`).

## Examples

```
BslReleaseRunner exampleRecorded
```

## Design Rationale

- I stop at the first failure and undo nothing: a pushed commit or tag cannot be taken back safely, and the steps after a failure depend on it (a parent pins a tag that must exist). What is done stays done, and my report says where to take over by hand.
- I catch any `Error` of a step: git, the network or a full disk fail in many ways, and the user needs the message, not a debugger in the middle of a release.
- I run the plan I was given, not the choices of the tree as they are when I run: what the user accepted is what is run.

## Usage

1. Created by `BslReleaseTree>>runner` with the plan of the tree and its access (`plan:access:`).
2. `StBaselinerReleasePresenter>>runRelease` sends me `run`, once, and shows my `text`.
3. `done`, `failure` (the step -> why) and `remaining` answer the result; `isSuccess` whether every step was made.

Run me once: a second `run` would make the steps again.
"
Class {
	#name : 'BslReleaseRunner',
	#superclass : 'Object',
	#instVars : [
		'plan',
		'access',
		'done',
		'failure'
	],
	#category : 'NewTools-Baseliner-Release',
	#package : 'NewTools-Baseliner-Release'
}

{ #category : 'examples' }
BslReleaseRunner class >> exampleRecorded [
	"What a run reports, once successful, once stopped by a failure"

	<example>
	^ {
		  self instanceRecorded run text.
		  self instanceFailingToPush text } inspect
]

{ #category : 'instances' }
BslReleaseRunner class >> instanceFailingToPush [
	"The release of Clap as v1.0.1 from a recorded tree, run, stopped by a refused push of its tag"

	<sampleInstance>
	| tree runner |
	tree := BslReleaseTree instanceRecorded.
	tree selectForRelease: (tree nodeNamed: 'Clap').
	tree access repository: (tree nodeNamed: 'Clap') projectUrl failOn: #pushTag.
	runner := self plan: tree plan access: tree access.
	runner run.
	^ runner
]

{ #category : 'instances' }
BslReleaseRunner class >> instanceRecorded [
	"Clap released as v1.0.1 from a recorded tree, not run yet"

	<sampleInstance>
	| tree |
	tree := BslReleaseTree instanceRecorded.
	tree selectForRelease: (tree nodeNamed: 'Clap').
	^ self plan: tree plan access: tree access
]

{ #category : 'instance creation' }
BslReleaseRunner class >> plan: aReleasePlan access: aRepositoryAccess [
	"A runner making the steps of aReleasePlan through aRepositoryAccess, once"

	^ self new
		  setPlan: aReleasePlan access: aRepositoryAccess;
		  yourself
]

{ #category : 'accessing' }
BslReleaseRunner >> access [

	^ access
]

{ #category : 'accessing' }
BslReleaseRunner >> done [
	"The steps made, in order"

	^ done
]

{ #category : 'private - running' }
BslReleaseRunner >> failed: aStep because: aString [

	failure := aStep -> aString
]

{ #category : 'accessing' }
BslReleaseRunner >> failure [
	"The step that failed -> why, nil when none failed"

	^ failure
]

{ #category : 'testing' }
BslReleaseRunner >> isSuccess [

	^ failure isNil and: [ self remaining isEmpty ]
]

{ #category : 'private - running' }
BslReleaseRunner >> make: aStep [
	"Make aStep and answer whether it was made; when it fails, keep why"

	[ aStep runWith: self ]
		on: Error
		do: [ :error |
			self failed: aStep because: error messageText.
			^ false ].
	done add: aStep.
	^ true
]

{ #category : 'accessing' }
BslReleaseRunner >> plan [

	^ plan
]

{ #category : 'printing' }
BslReleaseRunner >> print: someSteps from: anIndex titled: aString on: aStream [

	someSteps ifEmpty: [ ^ self ].
	aStream nextPutAll: aString.
	someSteps doWithIndex: [ :each :index |
		aStream
			cr;
			nextPutAll: '  ';
			print: index + anIndex - 1;
			nextPutAll: '. ';
			nextPutAll: each text ]
]

{ #category : 'printing' }
BslReleaseRunner >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		print: done size;
		nextPut: $/;
		print: plan steps size;
		nextPutAll: ' steps done)'
]

{ #category : 'accessing' }
BslReleaseRunner >> remaining [
	"The steps not made: the one that failed and those after it"

	^ plan steps allButFirst: done size
]

{ #category : 'running' }
BslReleaseRunner >> run [
	"Make the steps of my plan in order, and stop at the first that fails: what is done stays done, so that the user sees where the release stopped and why"

	plan steps do: [ :each | (self make: each) ifFalse: [ ^ self ] ]
]

{ #category : 'initialization' }
BslReleaseRunner >> setPlan: aReleasePlan access: aRepositoryAccess [

	plan := aReleasePlan.
	access := aRepositoryAccess.
	done := OrderedCollection new
]

{ #category : 'printing' }
BslReleaseRunner >> text [
	"What the run did, for the user: the steps done, the one that failed and why, and the steps not done, numbered as in the plan"

	^ String streamContents: [ :stream |
		  self
			  print: done
			  from: 1
			  titled: 'Done'
			  on: stream.
		  failure ifNotNil: [
			  stream position > 0 ifTrue: [
				  stream
					  cr;
					  cr ].
			  self
				  print: { failure key }
				  from: done size + 1
				  titled: 'Failed'
				  on: stream.
			  stream
				  cr;
				  nextPutAll: '     ';
				  nextPutAll: failure value.
			  stream
				  cr;
				  cr.
			  self
				  print: self remaining allButFirst
				  from: done size + 2
				  titled: 'Not done'
				  on: stream ] ]
]
