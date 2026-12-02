"
I check that a document on a baseline class writes each change to the class at once: applying a transformation compiles the methods it changes, undo compiles them back, and both refuse, changing nothing, when the class was changed elsewhere since. A document given as text only keeps its changes.

My baseline classes are built in a private environment, installed nowhere and compiled without logging.
"
Class {
	#name : 'BslDocumentWritingTest',
	#superclass : 'BslBaselineTestCase',
	#instVars : [
		'environment'
	],
	#category : 'NewTools-Baseliner-Transformations-Tests',
	#package : 'NewTools-Baseliner-Transformations-Tests'
}

{ #category : 'helpers' }
BslDocumentWritingTest >> addModelTo: aDocument [

	aDocument apply: (BslAddPackage name: 'Fixture-Model')
]

{ #category : 'tests' }
BslDocumentWritingTest >> changeElsewhere: aClass [
	"Change the baseline method of aClass as a browser would, behind the back of the documents on it"

	aClass
		compile: ((aClass >> #baseline:) sourceCode copyReplaceAll: 'Fixture-Tests' with: 'Fixture-Specs')
		classified: #baselines
		withStamp: nil
		notifying: nil
		logSource: false
]

{ #category : 'helpers' }
BslDocumentWritingTest >> classWithFixture [
	"A BaselineOf class built in my private environment from the fixture, installed nowhere and compiled without logging"

	| class |
	environment := SystemEnvironment new.
	environment codeChangeAnnouncer: Announcer new.
	environment
		at: #BaselineOf put: BaselineOf;
		at: #FixedLayout put: FixedLayout.
	class := (BaselineOf << #BaselineOfBslFixture)
		         environment: environment;
		         build.
	environment at: class name put: class.
	(BslBaselineDocument onTonelString: self fixtureTonel) methodDefinitions do: [ :each |
		class compile: each source classified: each category withStamp: nil notifying: nil logSource: false ].
	^ class
]

{ #category : 'tests' }
BslDocumentWritingTest >> testADocumentGivenAsTextKeepsItsChanges [

	| document |
	document := BslBaselineDocument onTonelString: self fixtureTonel.
	self addModelTo: document.
	self assert: ((document sourceOf: #baseline:) includesSubstring: 'Fixture-Model').
	self assert: document canUndo
]

{ #category : 'tests' }
BslDocumentWritingTest >> testAppliedTogetherAreWrittenAndUndoneTogether [

	| class document original |
	class := self classWithFixture.
	original := (class >> #baseline:) sourceCode.
	document := BslBaselineDocument onClass: class.
	document applyAll: {
		(BslAddPackage name: 'Fixture-Model').
		(BslAddPackage name: 'Fixture-Extra') }.
	self assert: ((class >> #baseline:) sourceCode includesSubstring: 'Fixture-Extra').
	self assert: document appliedTransformations size equals: 2.
	document undo.
	self assert: (class >> #baseline:) sourceCode equals: original
]

{ #category : 'tests' }
BslDocumentWritingTest >> testApplyingCompilesTheChangedMethodsIntoTheClass [

	| class document |
	class := self classWithFixture.
	document := BslBaselineDocument onClass: class.
	self addModelTo: document.
	self assert: (class >> #baseline:) sourceCode equals: (document sourceOf: #baseline:).
	self assert: ((class >> #baseline:) sourceCode includesSubstring: 'Fixture-Model').
	self assert: (class >> #baseline:) protocolName equals: #baselines
]

{ #category : 'tests' }
BslDocumentWritingTest >> testApplyingLeavesTheOtherMethodsOfTheClass [

	| class method document |
	class := self classWithFixture.
	method := class >> #declareProjectsIn:.
	document := BslBaselineDocument onClass: class.
	self addModelTo: document.
	self assert: class >> #declareProjectsIn: identicalTo: method
]

{ #category : 'tests' }
BslDocumentWritingTest >> testApplyingToAClassChangedElsewhereRaisesErrorAndChangesNothing [

	| class document before |
	class := self classWithFixture.
	document := BslBaselineDocument onClass: class.
	before := document sourceOf: #baseline:.
	self changeElsewhere: class.
	self should: [ self addModelTo: document ] raise: BslCannotSave.
	self assert: (document sourceOf: #baseline:) equals: before.
	self deny: document canUndo.
	self deny: ((class >> #baseline:) sourceCode includesSubstring: 'Fixture-Model')
]

{ #category : 'tests' }
BslDocumentWritingTest >> testUndoCompilesThePreviousMethodsBack [

	| class document original |
	class := self classWithFixture.
	original := (class >> #baseline:) sourceCode.
	document := BslBaselineDocument onClass: class.
	self addModelTo: document.
	document undo.
	self assert: (class >> #baseline:) sourceCode equals: original.
	self assert: (document sourceOf: #baseline:) equals: original.
	self deny: document canUndo
]

{ #category : 'tests' }
BslDocumentWritingTest >> testUndoOfAClassChangedElsewhereRaisesErrorAndChangesNothing [

	| class document applied |
	class := self classWithFixture.
	document := BslBaselineDocument onClass: class.
	self addModelTo: document.
	applied := document sourceOf: #baseline:.
	self changeElsewhere: class.
	self should: [ document undo ] raise: BslCannotSave.
	self assert: (document sourceOf: #baseline:) equals: applied.
	self assert: document canUndo
]
