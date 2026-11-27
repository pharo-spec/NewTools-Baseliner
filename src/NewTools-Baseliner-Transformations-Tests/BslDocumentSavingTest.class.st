"
I test how a document knows its unsaved changes and saves them back to a Tonel file or to a class, and when saving is refused. The class is built in a private environment and its methods compiled without logging, so the tests leave no class nor source in the image.
"
Class {
	#name : 'BslDocumentSavingTest',
	#superclass : 'BslBaselineTestCase',
	#instVars : [
		'environment'
	],
	#category : 'NewTools-Baseliner-Transformations-Tests',
	#package : 'NewTools-Baseliner-Transformations-Tests'
}

{ #category : 'helpers' }
BslDocumentSavingTest >> addModelTo: aDocument [

	aDocument apply: (BslAddPackage name: 'Fixture-Model')
]

{ #category : 'helpers' }
BslDocumentSavingTest >> classWithFixture [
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

{ #category : 'helpers' }
BslDocumentSavingTest >> fileWithFixture [
	"A Tonel file in a memory file system, with LF line endings as Tonel writes them: the fixture baseline, its class comment and two methods"

	| file |
	file := FileSystem memory / 'src' / 'BaselineOfBslFixture' / 'BaselineOfBslFixture.class.st'.
	file parent ensureCreateDirectory.
	file writeStreamDo: [ :stream | stream nextPutAll: self fixtureFileContents ].
	^ file
]

{ #category : 'helpers' }
BslDocumentSavingTest >> fixtureFileContents [

	^ ('"
I am a fixture.
"
' , self fixtureTonel) withLineEndings: String lf
]

{ #category : 'helpers' }
BslDocumentSavingTest >> fixtureFileContentsWithModel [
	"The fixture file once the package Fixture-Model is added: only the end of the common block changes"

	^ self fixtureFileContents
		  copyReplaceAll: '''default'' with: #( ''Core'' ''Fixture-UI'' ) ].'
		  with: '''default'' with: #( ''Core'' ''Fixture-UI'' ).' , String lf , '		spec package: ''Fixture-Model'' ].'
]

{ #category : 'helpers' }
BslDocumentSavingTest >> rewrite: aFile with: aString [
	"Change aFile behind the back of a document"

	aFile ensureDelete.
	aFile writeStreamDo: [ :stream | stream nextPutAll: aString ]
]

{ #category : 'tests - unsaved changes' }
BslDocumentSavingTest >> testANewDocumentHasNoUnsavedChanges [

	| document |
	document := BslBaselineDocument onTonelFile: self fileWithFixture.
	self deny: document hasUnsavedChanges.
	self assert: document unsavedChanges isEmpty
]

{ #category : 'tests - saving' }
BslDocumentSavingTest >> testASavedFileReadsAsTheDocument [

	| file document |
	file := self fileWithFixture.
	document := BslBaselineDocument onTonelFile: file.
	self addModelTo: document.
	document save.
	self assert: ((BslBaselineDocument onTonelFile: file) sourceOf: #baseline:) lines equals: (document sourceOf: #baseline:) lines
]

{ #category : 'tests - saving errors' }
BslDocumentSavingTest >> testSavingAClassChangedSinceReadingRaisesError [

	| class document |
	class := self classWithFixture.
	document := BslBaselineDocument onClass: class.
	self addModelTo: document.
	class
		compile: ((class >> #baseline:) sourceCode copyReplaceAll: 'Fixture-Tests' with: 'Fixture-Specs')
		classified: #baselines
		withStamp: nil
		notifying: nil
		logSource: false.
	self should: [ document save ] raise: BslCannotSave
]

{ #category : 'tests - saving errors' }
BslDocumentSavingTest >> testSavingADocumentGivenAsTextRaisesError [

	| document |
	document := BslBaselineDocument onTonelString: self fixtureTonel.
	self addModelTo: document.
	self should: [ document save ] raise: BslCannotSave
]

{ #category : 'tests - saving errors' }
BslDocumentSavingTest >> testSavingAFileChangedSinceReadingRaisesError [

	| file document |
	file := self fileWithFixture.
	document := BslBaselineDocument onTonelFile: file.
	self addModelTo: document.
	self rewrite: file with: (self fixtureFileContents copyReplaceAll: 'Fixture-Tests' with: 'Fixture-Specs').
	self should: [ document save ] raise: BslCannotSave
]

{ #category : 'tests - saving' }
BslDocumentSavingTest >> testSavingCompilesTheChangedMethodsIntoTheClass [

	| class document |
	class := self classWithFixture.
	document := BslBaselineDocument onClass: class.
	self addModelTo: document.
	document save.
	self assert: (class >> #baseline:) sourceCode equals: (document sourceOf: #baseline:).
	self assert: (class >> #baseline:) protocolName equals: #baselines
]

{ #category : 'tests - saving' }
BslDocumentSavingTest >> testSavingEndsTheHistory [

	| document |
	document := BslBaselineDocument onTonelFile: self fileWithFixture.
	self addModelTo: document.
	document save.
	self deny: document canUndo.
	self deny: document hasUnsavedChanges
]

{ #category : 'tests - saving' }
BslDocumentSavingTest >> testSavingLeavesTheOtherMethodsOfTheClass [

	| class method document |
	class := self classWithFixture.
	method := class >> #declareProjectsIn:.
	document := BslBaselineDocument onClass: class.
	self addModelTo: document.
	document save.
	self assert: class >> #declareProjectsIn: identicalTo: method
]

{ #category : 'tests - saving' }
BslDocumentSavingTest >> testSavingRewritesOnlyTheChangedMethodsOfTheFile [

	| file document |
	file := self fileWithFixture.
	document := BslBaselineDocument onTonelFile: file.
	self addModelTo: document.
	document save.
	self assert: file contents equals: self fixtureFileContentsWithModel
]

{ #category : 'tests - saving' }
BslDocumentSavingTest >> testSavingWithoutChangesWritesNothing [

	| file document |
	file := self fileWithFixture.
	document := BslBaselineDocument onTonelFile: file.
	self rewrite: file with: 'changed elsewhere'.
	document save.
	self assert: file contents equals: 'changed elsewhere'
]

{ #category : 'tests - unsaved changes' }
BslDocumentSavingTest >> testTheUnsavedChangesGoFromTheReadSourceToTheCurrentOne [

	| document original change |
	document := BslBaselineDocument onTonelFile: self fileWithFixture.
	original := document sourceOf: #baseline:.
	self addModelTo: document.
	document apply: (BslAddPackage name: 'Fixture-Extra').
	self assert: document hasUnsavedChanges.
	self assert: document unsavedChanges size equals: 1.
	change := document unsavedChanges first.
	self assert: change selector equals: #baseline:.
	self assert: change oldSource equals: original.
	self assert: change newSource equals: (document sourceOf: #baseline:)
]

{ #category : 'tests - unsaved changes' }
BslDocumentSavingTest >> testUndoingEverythingLeavesNoUnsavedChanges [

	| document |
	document := BslBaselineDocument onTonelFile: self fileWithFixture.
	self addModelTo: document.
	document undo.
	self deny: document hasUnsavedChanges
]
