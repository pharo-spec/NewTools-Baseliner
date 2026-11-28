"
I test `StBaselinerReleasePresenter` on a tree read from recorded repositories (`BslReleaseTree instanceRecorded`): the rows and their texts, what the selected project shows, the title, and Refresh reading the repositories again.
"
Class {
	#name : 'StBaselinerReleasePresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'tree',
		'presenter'
	],
	#category : 'NewTools-Baseliner-UI-Tests',
	#package : 'NewTools-Baseliner-UI-Tests'
}

{ #category : 'helpers' }
StBaselinerReleasePresenterTest >> clap [

	^ tree nodeNamed: 'Clap'
]

{ #category : 'helpers' }
StBaselinerReleasePresenterTest >> selectClap [
	"Clap is the first dependency of the root"

	presenter projectTree selectPath: #( 1 1 )
]

{ #category : 'running' }
StBaselinerReleasePresenterTest >> setUp [

	super setUp.
	tree := BslReleaseTree instanceRecorded.
	presenter := StBaselinerReleasePresenter newApplication: SpApplication new model: tree
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testNoProjectSelectedShowsNoCommits [

	self assert: presenter commitList items isEmpty.
	self assert: presenter detailsText text isEmpty
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testRefreshReadsTheRepositoriesAgain [

	tree access beDirty: 'github://pharo-contributions/Clap'.
	presenter refresh.
	self assert: self clap state equals: #notReady.
	self assert: presenter projectTree roots asArray equals: { tree root }
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testSelectingAProjectShowsItsCommits [

	self selectClap.
	self assert: presenter commitList items asArray equals: self clap commits asArray
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testSelectingAProjectShowsItsState [

	self selectClap.
	self assert: (presenter detailsText text includesSubstring: self clap stateText).
	self assert: (presenter detailsText text includesSubstring: 'github://pharo-contributions/Clap:v1.0.0/src').
	self assert: (presenter detailsText text includesSubstring: 'Root')
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testTheChildrenOfAProjectAreItsDependencies [

	self selectClap.
	self assert: presenter projectTree selectedItem identicalTo: self clap
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testTheColumns [

	self
		assert: (presenter projectTree columns collect: [ :each | each title ] as: Array)
		equals: #( 'Project' 'State' 'Latest tag' 'Commits' 'Details' )
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testTheColumnsOfAProjectNeedingRelease [

	self assert: (self textsOf: self clap) equals: #( 'needs release' 'v1.0.0' '2' '2 commits after v1.0.0' )
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testTheColumnsOfAProjectNotSupported [

	self
		assert: (self textsOf: (tree nodeNamed: 'Shapes'))
		equals: #( 'not supported yet' '' '' 'not on GitHub: gitlab://pharo-contributions/Shapes:v1.0.0' )
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testTheColumnsShowTheTexts [
	"The text columns of the tree are those whose texts textsOf: answers"

	self
		assert: (presenter projectTree columns allButFirst collect: [ :each | each title ] as: Array)
		equals: (presenter textColumns collect: [ :each | each key key ] as: Array)
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testTheRootOfTheTreeIsTheOnlyRoot [

	self assert: presenter projectTree roots asArray equals: { tree root }
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testTheTitleNamesTheProject [

	self assert: presenter windowTitle equals: 'Release of Root'
]

{ #category : 'helpers' }
StBaselinerReleasePresenterTest >> textsOf: aNode [

	^ (presenter textsOf: aNode) asArray
]
