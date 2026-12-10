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
	"Clap as the tree has it now: selecting a project reads the tree again, into new nodes"

	^ tree nodeNamed: 'Clap'
]

{ #category : 'helpers' }
StBaselinerReleasePresenterTest >> findingActionNamesOf: aName [

	^ (presenter findingActionsFor: (tree nodeNamed: aName)) collect: [ :each | each key ] as: Array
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

{ #category : 'tests - findings' }
StBaselinerReleasePresenterTest >> testAFlaggedProjectOffersTheActionsOfItsFindings [

	self useTreeWithAProjectOnABranch.
	self
		assert: (self findingActionNamesOf: 'Zork')
		equals: #( 'Update the clone of github://pharo-contributions/Zork' 'Pin Zork to a recent version...' )
]

{ #category : 'tests - findings' }
StBaselinerReleasePresenterTest >> testAProjectNotFlaggedOffersNoActionOfFindings [

	self useTreeWithAProjectOnABranch.
	self assert: (self findingActionNamesOf: 'Clap') isEmpty
]

{ #category : 'tests - selection' }
StBaselinerReleasePresenterTest >> testAProposalChoosesItsTag [

	presenter selectForRelease: self clap.
	self selectClap.
	presenter proposalButtons last click.
	self assert: (tree tagOf: self clap) equals: 'v2.0.0'.
	self assert: presenter tagInput text equals: 'v2.0.0'
]

{ #category : 'tests - selection' }
StBaselinerReleasePresenterTest >> testARefusedTagIsExplainedAndNotTaken [

	presenter selectForRelease: self clap.
	self selectClap.
	presenter tagInput text: 'v1.0.0'.
	self assert: presenter refusalLabel label equals: 'v1.0.0 already exists'.
	self assert: (tree tagOf: self clap) equals: 'v1.0.1'
]

{ #category : 'tests - baselines' }
StBaselinerReleasePresenterTest >> testBrowsingIsDisabledForAProjectNotLoaded [

	presenter projectTree selectPath: #( 1 ).
	self deny: presenter projectMenu menuGroups first menuItems first isEnabled
]

{ #category : 'tests - baselines' }
StBaselinerReleasePresenterTest >> testBrowsingIsEnabledForAProjectLoaded [

	self selectClap.
	self assert: presenter projectMenu menuGroups first menuItems first isEnabled
]

{ #category : 'tests - baselines' }
StBaselinerReleasePresenterTest >> testBrowsingTheBaselineOfAProjectOpensACodeBrowserOnIt [

	| browser |
	browser := presenter browseBaselineOf: self clap.
	[ self assert: browser classSelection lastSelectedItem actualObject identicalTo: BaselineOfClap ] ensure: [ browser close ]
]

{ #category : 'tests - menus' }
StBaselinerReleasePresenterTest >> testCommitIsDisabledWithoutAnIcebergClone [
	"The recorded access reads no Iceberg repository: nothing to commit"

	| item |
	presenter projectTree selectItem: self clap.
	item := presenter projectMenu menuGroups first menuItems detect: [ :each | each name = 'Commit...' ].
	self deny: item isEnabled
]

{ #category : 'tests - selection' }
StBaselinerReleasePresenterTest >> testDeselectingAProject [

	presenter selectForRelease: self clap.
	presenter deselectForRelease: self clap.
	self deny: (tree isSelected: self clap).
	self assert: (self textsOf: self clap) third equals: ''
]

{ #category : 'tests - baselines' }
StBaselinerReleasePresenterTest >> testEditingAProjectWithoutBaselineOpensNothing [

	self assert: (presenter editBaselineOf: (tree nodeNamed: 'Shapes')) isNil
]

{ #category : 'tests - baselines' }
StBaselinerReleasePresenterTest >> testEditingTheBaselineOfAProjectOpensTheBaselinerOnIt [

	| baseliner |
	baseliner := presenter editBaselineOf: self clap.
	[
		self assert: (baseliner isKindOf: StBaselinerPresenter).
		self assert: baseliner model baselineClassName equals: 'BaselineOfClap' ] ensure: [ baseliner window close ]
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testNoProjectSelectedShowsNoCommits [

	self assert: presenter commitList items isEmpty.
	self assert: presenter detailsText text isEmpty
]

{ #category : 'tests - menus' }
StBaselinerReleasePresenterTest >> testOpenRepositoryIsDisabledWithoutAnIcebergClone [
	"The recorded access reads no Iceberg repository"

	| item |
	presenter projectTree selectItem: self clap.
	item := presenter projectMenu menuGroups first menuItems detect: [ :each | each name = 'Open repository' ].
	self deny: item isEnabled
]

{ #category : 'tests - opening' }
StBaselinerReleasePresenterTest >> testOpeningFromTheImageChangesNothingWhenCancelled [

	SpWindowSimulateOpenModal value: [ :dialog | dialog close ] during: [ presenter openFromImage ].
	self assert: presenter model identicalTo: tree
]

{ #category : 'tests - opening' }
StBaselinerReleasePresenterTest >> testOpeningFromTheImageOffersTheBaselines [

	| items |
	items := OrderedCollection new.
	SpWindowSimulateOpenModal
		value: [ :dialog |
			items addAll: dialog presenter itemsList items.
			dialog close ]
		during: [ presenter openFromImage ].
	self assert: (items includes: BaselineOfMetacello).
	self assert: (items allSatisfy: [ :each | each inheritsFrom: BaselineOf ])
]

{ #category : 'tests - opening' }
StBaselinerReleasePresenterTest >> testOpeningFromTheImageReadsTheRepositoriesThroughTheSameAccess [

	SpWindowSimulateOpenModal
		value: [ :dialog |
			dialog presenter searchValue: 'BaselineOfMetacello'.
			dialog beOk.
			dialog close ]
		during: [ presenter openFromImage ].
	self assert: presenter model access identicalTo: tree access
]

{ #category : 'tests - opening' }
StBaselinerReleasePresenterTest >> testOpeningFromTheImageShowsTheReleaseOfTheChosenBaseline [

	SpWindowSimulateOpenModal
		value: [ :dialog |
			dialog presenter searchValue: 'BaselineOfMetacello'.
			dialog beOk.
			dialog close ]
		during: [ presenter openFromImage ].
	self assert: presenter model document origin baselineClass identicalTo: BaselineOfMetacello.
	self assert: presenter projectTree roots asArray equals: { presenter model root }.
	self assert: presenter model root name equals: 'Metacello'
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testRefreshIsTheRightmostButtonOfTheToolbar [

	self assert: presenter toolbar rightItems last label equals: 'Refresh'
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testRefreshReadsTheRepositoriesAgain [

	tree access beDirty: 'github://pharo-contributions/Clap'.
	presenter refresh.
	self assert: self clap state equals: #notReady.
	self assert: presenter projectTree roots asArray equals: { tree root }
]

{ #category : 'tests - release' }
StBaselinerReleasePresenterTest >> testReleaseAsksBeforeRunning [

	presenter selectForRelease: self clap.
	SpWindowSimulateOpenModal value: [ :dialog | dialog close ] during: [ presenter releaseSelection ].
	self assert: tree access actions isEmpty
]

{ #category : 'tests - release' }
StBaselinerReleasePresenterTest >> testReleaseShowsWhatWasDone [

	| shown |
	presenter selectForRelease: self clap.
	shown := OrderedCollection new.
	SpWindowSimulateOpenModal
		value: [ :dialog |
			shown add: dialog title.
			dialog
				beOk;
				close ]
		during: [ presenter releaseSelection ].
	self assert: shown asArray equals: #( 'Release of Root' 'Release of Root: done' )
]

{ #category : 'tests - release' }
StBaselinerReleasePresenterTest >> testRunReleaseMakesThePlan [

	presenter selectForRelease: self clap.
	presenter runRelease.
	self
		assert: tree access actions asArray
		equals: #( 'tag Clap v1.0.1' 'push the tag v1.0.1 of Clap' 'save BaselineOfRoot of Root' 'commit Root "Pin Clap to v1.0.1"' )
]

{ #category : 'tests - release' }
StBaselinerReleasePresenterTest >> testRunReleaseReadsTheTreeAgain [

	presenter selectForRelease: self clap.
	presenter runRelease.
	self assert: self clap currentTag name equals: 'v1.0.1'.
	self deny: presenter releaseButton isEnabled
]

{ #category : 'tests - selection' }
StBaselinerReleasePresenterTest >> testSelectingAProjectInTheOpenWindowShowsIt [
	"Expanding the rows of the tree read again selects rows in Morphic: the selection is still the one of the user"

	| window |
	window := presenter open.
	[
		presenter selectForRelease: self clap.
		presenter projectTree selectPath: #( 1 1 ).
		self assert: presenter projectTree selectedItem identicalTo: self clap.
		self assert: (presenter detailsText text includesSubstring: self clap stateText).
		self assert: presenter proposalButtons first isEnabled ] ensure: [ window close ]
]

{ #category : 'tests - selection' }
StBaselinerReleasePresenterTest >> testSelectingAProjectKeepsTheRowSelected [

	self selectClap.
	presenter selectForRelease: self clap.
	self assert: presenter projectTree selectedItem identicalTo: self clap
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testSelectingAProjectShowsItsCommits [

	self selectClap.
	self assert: presenter commitList items asArray equals: self clap commits asArray
]

{ #category : 'tests - selection' }
StBaselinerReleasePresenterTest >> testSelectingAProjectShowsItsNewTag [

	presenter selectForRelease: self clap.
	self assert: (self textsOf: self clap) third equals: 'v1.0.1'
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testSelectingAProjectShowsItsState [

	self selectClap.
	self assert: (presenter detailsText text includesSubstring: self clap stateText).
	self assert: (presenter detailsText text includesSubstring: 'github://pharo-contributions/Clap:v1.0.0/src').
	self assert: (presenter detailsText text includesSubstring: 'Root')
]

{ #category : 'tests - findings' }
StBaselinerReleasePresenterTest >> testTheActionsOfSeveralFindingsOfAProjectAreListedOnce [

	self useTreeWithZorkOn: 'github://pharo-contributions/Zork:master/src'.
	self
		assert: (self findingActionNamesOf: 'Zork')
		equals:
		#( 'Update the clone of github://pharo-contributions/Zork' 'Pin Zork to a recent version...' 'Remove the source folder ''src'' from the repository of ''Zork''' )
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
		equals: #( 'Project' 'Release' 'State' 'Current version' 'New version' 'Commits' 'Details' )
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testTheColumnsOfAProjectNeedingRelease [

	self assert: (self textsOf: self clap) equals: #( 'needs release' 'v1.0.0' '' '2' '2 commits after v1.0.0' )
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testTheColumnsOfAProjectNotSupported [

	self
		assert: (self textsOf: (tree nodeNamed: 'Shapes'))
		equals:
		#( 'not supported yet' '' '' '' 'its repository, gitlab://pharo-contributions/Shapes:v1.0.0, is not on GitHub: only projects on GitHub can be released for now.' )
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testTheColumnsShowTheTexts [
	"The text columns of the tree are those whose texts textsOf: answers"

	self
		assert: ((presenter projectTree columns allButFirst: 2) collect: [ :each | each title ] as: Array)
		equals: (presenter textColumns collect: [ :each | each key key ] as: Array)
]

{ #category : 'tests - findings' }
StBaselinerReleasePresenterTest >> testTheMenuOfAFlaggedProjectListsTheActionsOfItsFindings [

	self useTreeWithAProjectOnABranch.
	presenter projectTree selectItem: (tree nodeNamed: 'Zork').
	self
		assert: (presenter projectMenu menuGroups last menuItems collect: [ :each | each name ] as: Array)
		equals: #( 'Update the clone of github://pharo-contributions/Zork' 'Pin Zork to a recent version...' )
]

{ #category : 'tests - baselines' }
StBaselinerReleasePresenterTest >> testTheMenuOfAProjectBrowsesAndEditsItsBaseline [

	self selectClap.
	self
		assert: (presenter projectMenu menuGroups first menuItems collect: [ :each | each name ] as: Array)
		equals: #( 'Browse baseline' 'Edit baseline' 'Open repository' 'Commit...' )
]

{ #category : 'tests - baselines' }
StBaselinerReleasePresenterTest >> testTheMenuWithoutProjectIsEmpty [

	self assert: presenter projectMenu menuGroups isEmpty
]

{ #category : 'tests - plan' }
StBaselinerReleasePresenterTest >> testThePlanButtonIsDisabledOnceNothingIsSelected [

	presenter selectForRelease: self clap.
	presenter deselectForRelease: self clap.
	self deny: presenter planButton isEnabled
]

{ #category : 'tests - plan' }
StBaselinerReleasePresenterTest >> testThePlanButtonIsDisabledWithoutSelection [

	self deny: presenter planButton isEnabled
]

{ #category : 'tests - plan' }
StBaselinerReleasePresenterTest >> testThePlanButtonIsEnabledOnceAProjectIsSelected [

	presenter selectForRelease: self clap.
	self assert: presenter planButton isEnabled
]

{ #category : 'tests - plan' }
StBaselinerReleasePresenterTest >> testThePlanShowsTheStepsOfTheSelection [

	| shown |
	presenter selectForRelease: self clap.
	shown := nil.
	SpWindowSimulateOpenModal
		value: [ :dialog |
			shown := dialog presenter planText text.
			dialog close ]
		during: [ presenter showPlan ].
	self assert: shown equals: tree plan text
]

{ #category : 'tests - selection' }
StBaselinerReleasePresenterTest >> testTheProposalsNameTheirTags [

	presenter selectForRelease: self clap.
	self selectClap.
	self
		assert: (presenter proposalButtons collect: [ :each | each label ] as: Array)
		equals: #( 'Patch v1.0.1' 'Minor v1.1.0' 'Major v2.0.0' )
]

{ #category : 'tests - release' }
StBaselinerReleasePresenterTest >> testTheReleaseButtonIsDisabledWithoutSelection [

	self deny: presenter releaseButton isEnabled
]

{ #category : 'tests - release' }
StBaselinerReleasePresenterTest >> testTheReleaseButtonIsEnabledOnceAProjectIsSelected [

	presenter selectForRelease: self clap.
	self assert: presenter releaseButton isEnabled
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testTheRootOfTheTreeIsTheOnlyRoot [

	self assert: presenter projectTree roots asArray equals: { tree root }
]

{ #category : 'tests - findings' }
StBaselinerReleasePresenterTest >> testTheRootOffersNoActionOfFindings [

	self useTreeWithAProjectOnABranch.
	self assert: (self findingActionNamesOf: 'Root') isEmpty
]

{ #category : 'tests - selection' }
StBaselinerReleasePresenterTest >> testTheTagOfAProjectNotSelectedCannotBeChosen [

	self selectClap.
	self deny: presenter tagInput isEnabled.
	self deny: (presenter proposalButtons anySatisfy: [ :each | each isEnabled ])
]

{ #category : 'tests - selection' }
StBaselinerReleasePresenterTest >> testTheTagOfASelectedProjectCanBeTyped [

	presenter selectForRelease: self clap.
	self selectClap.
	presenter tagInput text: 'v1.2.0'.
	self assert: (tree tagOf: self clap) equals: 'v1.2.0'.
	self assert: presenter refusalLabel label isEmpty
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testTheTitleNamesTheProject [

	self assert: presenter windowTitle equals: 'Release of Root'
]

{ #category : 'tests' }
StBaselinerReleasePresenterTest >> testTheWindowOpens [

	| window |
	window := presenter open.
	[ self assert: window isOpen ] ensure: [ window close ]
]

{ #category : 'tests - findings' }
StBaselinerReleasePresenterTest >> testUpdatingTheCloneFromAFlaggedProjectFetchesIt [

	self useTreeWithAProjectOnABranch.
	((presenter findingActionsFor: (tree nodeNamed: 'Zork')) detect: [ :each | each key beginsWith: 'Update' ]) value value.
	self assert: (tree access fetches occurrencesOf: 'github://pharo-contributions/Zork') equals: 2
]

{ #category : 'helpers' }
StBaselinerReleasePresenterTest >> textsOf: aNode [

	^ (presenter textsOf: aNode) asArray
]

{ #category : 'helpers' }
StBaselinerReleasePresenterTest >> useTreeWithAProjectOnABranch [
	"Root pins Clap, whose baseline makes Zork follow the branch master: Zork is not supported, and the Baseliner finds Zork unpinned in the baseline of Clap"

	self useTreeWithZorkOn: 'github://pharo-contributions/Zork:master'
]

{ #category : 'helpers' }
StBaselinerReleasePresenterTest >> useTreeWithZorkOn: aRepository [
	"Root pins Clap, whose baseline loads Zork from aRepository"

	| access rootDeclarations |
	access := BslRecordedRepositoryAccess new.
	access repository: 'github://pharo-contributions/Zork' commits: #( 'First' ).
	BslReleaseTree
		demoRecord: 'Clap'
		in: access
		commits: #( 'First' )
		declaring: ('spec project: ''Zork'' with: [ spec className: ''BaselineOfZork''; repository: ''{1}'' ].' format: { aRepository }).
	rootDeclarations := BslReleaseTree demoPin: 'Clap' at: 'v1.0.0'.
	BslReleaseTree
		demoRecord: 'Root'
		in: access
		commits: #( 'First' )
		declaring: rootDeclarations.
	tree := (BslReleaseTree
		         on: (BslBaselineDocument onTonelString: (BslReleaseTree demoBaselineOf: 'Root' declaring: rootDeclarations))
		         projectUrl: (BslReleaseTree demoUrlOf: 'Root')
		         access: access)
		        build;
		        yourself.
	presenter := StBaselinerReleasePresenter newApplication: SpApplication new model: tree
]
