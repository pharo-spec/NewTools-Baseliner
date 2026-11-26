"
I am the common superclass of the tests of the transformations. My fixture is a baseline declaring a project, two packages and two groups in a cascade (`fixtureLines`); `assert:gives:` applies a transformation and checks the new source line by line, that the new source can be read and validated, and that undo gives the original back.
"
Class {
	#name : 'BslTransformationTestCase',
	#superclass : 'BslBaselineTestCase',
	#instVars : [
		'document'
	],
	#category : 'NewTools-Baseliner-Transformations-Tests',
	#package : 'NewTools-Baseliner-Transformations-Tests'
}

{ #category : 'testing' }
BslTransformationTestCase class >> isAbstract [

	^ self == BslTransformationTestCase
]

{ #category : 'helpers' }
BslTransformationTestCase >> assert: aTransformation gives: aCollectionOfLines [
	"aTransformation changes the baseline method into the one declaring aCollectionOfLines; the new source can be read and validated, and undo gives the original source back"

	| original |
	original := document sourceOf: #baseline:.
	document apply: aTransformation.
	self assert: (document sourceOf: #baseline:) equals: (self sourceDeclaring: aCollectionOfLines).
	self assert: ((BslValidator on: document) validate findingsOfKind: #unreadableBaseline) isEmpty.
	document undo.
	self assert: (document sourceOf: #baseline:) equals: original
]

{ #category : 'helpers' }
BslTransformationTestCase >> assertRefused: aTransformation [

	self should: [ document apply: aTransformation ] raise: BslTransformationRefused
]

{ #category : 'helpers' }
BslTransformationTestCase >> baselineSource [

	^ document sourceOf: #baseline:
]

{ #category : 'helpers' }
BslTransformationTestCase >> documentDeclaring: aCollectionOfLines [

	^ BslBaselineDocument onMethods: { (self sourceDeclaring: aCollectionOfLines) }
]

{ #category : 'helpers' }
BslTransformationTestCase >> fixtureLines [
	"The declarations of the baseline the tests transform, one line each: a project, two packages and two groups in a cascade"

	^ #( 'spec baseline: ''Clap'' with: [ spec repository: ''github://o/clap:v1.0.0/src'' ].'
	     'spec package: ''Core''.' 'spec package: ''UI'' with: [ spec requires: #( ''Core'' ''Clap'' ) ].'
	     'spec' '	group: ''Base'' with: #( ''Core'' );' '	group: ''default'' with: #( ''Base'' ''UI'' )' )
]

{ #category : 'running' }
BslTransformationTestCase >> setUp [

	super setUp.
	document := self documentDeclaring: self fixtureLines
]

{ #category : 'helpers' }
BslTransformationTestCase >> sourceDeclaring: aCollectionOfLines [
	"The source of a baseline method declaring aCollectionOfLines in its block for #common, one line each"

	^ BslBaselineDocument baselineMethodDeclaring:
		  ((String with: Character cr with: Character tab with: Character tab) join: aCollectionOfLines)
]
