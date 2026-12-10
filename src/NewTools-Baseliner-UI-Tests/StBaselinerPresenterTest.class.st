"
I check `StBaselinerPresenter` at the presenter level, without opening a window: the profiles, the tree of the selected profile, the details and the source shown for a selected element or finding, and the findings with their summary.

My fixture baseline (`declarations`) has a project, packages (one for GemStone only), a group and a requirement naming something undeclared, read through the sandbox as all the baselines of the tests of the Baseliner.
"
Class {
	#name : 'StBaselinerPresenterTest',
	#superclass : 'BslBaselineTestCase',
	#instVars : [
		'presenter'
	],
	#category : 'NewTools-Baseliner-UI-Tests',
	#package : 'NewTools-Baseliner-UI-Tests'
}

{ #category : 'helpers' }
StBaselinerPresenterTest >> changeClap [
	"Pin Clap to another tag, without saving"

	presenter applyTransformation: (BslSetProjectRepository project: 'Clap' repository: 'github://o/clap:v1.1.0/src')
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> chooseTag: aTagName [
	"Change the tag of Clap, choosing aTagName among the tags offered; answer the transformation"

	| transformation |
	transformation := nil.
	SpWindowSimulateOpenModal
		value: [ :dialog |
			dialog presenter selectItem: aTagName.
			dialog
				beOk;
				close ]
		during: [ transformation := presenter changeTagTransformationFor: (self elementNamed: 'Clap') ].
	^ transformation
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> clapChildren [

	^ presenter childrenOf: (self elementNamed: 'Clap')
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> declarations [
	"A project, three packages (one for GemStone only), a group, and an undeclared requirement"

	^ 'spec baseline: ''Clap'' with: [ spec repository: ''github://o/clap:v1.0.0'' ].
		spec package: ''Core''.
		spec package: ''UI'' with: [ spec requires: #( ''Core'' ''Model'' ) ].
		spec group: ''default'' with: #( ''UI'' ).
		spec for: #gemstone do: [ spec package: ''Core-GemStone'' ]'
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> elementNamed: aName [

	^ (#( #projects #packages #groups ) flatCollect: [ :each | presenter elementsIn: each ]) detect: [ :each | each name = aName ]
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> findingKinds [

	^ presenter findingTable items collect: [ :each | each kind ] as: Array
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> findingMenuItemNames [
	"The names of the items of the menu of the #unpinnedProject finding"

	^ self findingMenuItemNames: self unpinnedFinding
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> findingMenuItemNames: aFinding [
	"The names of the actions of the menu of aFinding, between its first group, which explains it, and its last one, the tools on the whole baseline"

	^ ((presenter findingMenuFor: aFinding) menuGroups allButFirst allButLast flatCollect: [ :each | each menuItems ])
		  collect: [ :each | each name ]
		  as: Array
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> menuItemNames [
	"The names of the items of the menu of the selected element of the tree"

	^ (presenter elementMenu menuGroups flatCollect: [ :each | each menuItems ]) collect: [ :each | each name ] as: Array
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> missingDoItFinding [

	^ presenter findingTable items detect: [ :each | each kind = #missingDoIt ]
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> openReleaserOf: aName [
	"Open the releaser of the project aName, and answer it once closed; nil when none opens"

	| release |
	release := presenter openReleaseOf: (self elementNamed: aName).
	release ifNotNil: [ release window close ].
	^ release
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> packageNames [
	"The names of the packages the tree shows"

	^ (presenter elementsIn: #packages) collect: [ :each | each name ] as: Array
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> profileNamed: aString [

	^ presenter model profiles detect: [ :each | each name = aString ]
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> recordClapClone [
	"Read the repository of Clap from a record of its clone, whose baseline declares the package Clap-Core"

	| access |
	access := BslRecordedRepositoryAccess new.
	access repository: 'github://o/clap' commits: #( 'First' ).
	access repository: 'github://o/clap' baseline: (BslBaselineDocument
		 tonelNamed: 'BaselineOfClap'
		 withMethods: { (BslBaselineDocument baselineMethodDeclaring: 'spec package: ''Clap-Core''') }).
	presenter repositoryAccess: access
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> recordClapTags [
	"Read the repository of Clap from a record of seven commits, each tagged, the newest being v2.0.0"

	| access |
	access := BslRecordedRepositoryAccess new.
	access repository: 'github://o/clap' commits: #( 'a' 'b' 'c' 'd' 'e' 'f' 'g' ).
	#( 'v0.1.0' 'v1.0.0' 'v1.1.0' 'v1.2.0' 'release' 'v1.3.0' 'v2.0.0' ) doWithIndex: [ :each :index |
		access repository: 'github://o/clap' tag: each at: index ].
	presenter repositoryAccess: access
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> releaseAnswering: aBoolean [
	"Ask to release the baseline shown, answering aBoolean to whether to save it first, and accepting the save it then shows; answer the release window opened, nil when none is"

	| release |
	release := nil.
	presenter repositoryAccess: BslRecordedRepositoryAccess new.
	SpWindowSimulateOpenModal
		value: [ :dialog |
			((dialog presenter isKindOf: SpConfirmDialog) not or: [ aBoolean ]) ifTrue: [ dialog beOk ].
			dialog close ]
		during: [ release := presenter openRelease ].
	release ifNotNil: [ release window close ].
	^ release
]

{ #category : 'tests - requirers' }
StBaselinerPresenterTest >> requirerLines [

	^ presenter requirerList items collect: [ :each | presenter requirerList display value: each ]
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> selectElement: aName [
	"Select the element aName in the tree, under its category"

	| path |
	path := presenter elementPathOf: aName.
	presenter elementTree selectPath: path
]

{ #category : 'running' }
StBaselinerPresenterTest >> setUp [

	super setUp.
	presenter := StBaselinerPresenter newApplication: SpApplication new model: (self documentWithBaseline: self declarations).
	"The packages of the fixtures are not loaded: compare them with no code, except in the tests of level 2"
	presenter codeOrganizer: nil
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> sourcesMenuLabels [
	"The labels of the items of the Sources menu of the world, in order"

	^ ((PragmaMenuBuilder pragmaKeyword: #worldMenu model: nil) menuSpec items detect: [ :each | each label = 'Sources' ]) subMenu
		  items collect: [ :each | each label ] as: Array
]

{ #category : 'tests - browsing' }
StBaselinerPresenterTest >> testABaselineNotInTheImageHasNoBaselineClassOfTheImage [

	self assert: presenter imageBaselineClass isNil
]

{ #category : 'tests - menus' }
StBaselinerPresenterTest >> testACleanProjectHasNoCleaning [

	self useBaseline: 'spec project: ''Clap'' with: [ spec className: ''BaselineOfClap''; repository: ''github://o/clap:v1.0.0'' ]'.
	self deny: ((presenter actionsFor: (presenter elementNamed: 'Clap')) anySatisfy: [ :each | each key = 'Cleaning' ])
]

{ #category : 'tests - menus' }
StBaselinerPresenterTest >> testACopyOfALoadedBaselineIsLoaded [
	"Its baseline class is the one of the project it copies, not BaselineOf<its name>"

	self useBaseline:
		'spec baseline: ''Baseliner'' with: [ spec className: ''BaselineOfNewToolsBaseliner''; repository: ''github://o/b:v1.0.0'' ].
	spec project: ''Baseliner Tests'' copyFrom: ''Baseliner'' with: [ spec loads: #( ''Tests'' ) ]'.
	self assert: (presenter baselineClassOfProject: (presenter elementNamed: 'Baseliner Tests')) equals: BaselineOfNewToolsBaseliner.
	self deny: ((presenter menuFor: (presenter elementNamed: 'Baseliner Tests')) menuGroups anySatisfy: [ :group |
		 group menuItems anySatisfy: [ :item | item name = 'Open Iceberg' ] ])
]

{ #category : 'tests - dependents' }
StBaselinerPresenterTest >> testADependencyHasNoActions [

	self useLoadedClapDeclaring: 'spec baseline: ''Zork'' with: [ spec repository: ''github://o/zork:v2.0.0/src'' ]'.
	presenter dependentsCheckBox state: true.
	self assert: (presenter actionsFor: self clapChildren first) isEmpty
]

{ #category : 'tests - dependents' }
StBaselinerPresenterTest >> testADependencyHasNoBackgroundWithoutTheStylesOfTheBaseliner [

	self useLoadedClapDeclaring: 'spec baseline: ''Zork'' with: [ spec repository: ''github://o/zork:v2.0.0/src'' ]'.
	presenter dependentsCheckBox state: true.
	self assert: (presenter backgroundColorOf: self clapChildren first) isNil
]

{ #category : 'tests - dependents' }
StBaselinerPresenterTest >> testADependencyHasTheBackgroundOfDependencies [

	self useStylesOfTheBaseliner.
	self useLoadedClapDeclaring: 'spec baseline: ''Zork'' with: [ spec repository: ''github://o/zork:v2.0.0/src'' ]'.
	presenter dependentsCheckBox state: true.
	self assert: (presenter backgroundColorOf: self clapChildren first) equals: Smalltalk ui theme colorPalette lightBackgroundColor
]

{ #category : 'tests - fixes' }
StBaselinerPresenterTest >> testAFindingOnAProjectWithACloneActionShowsAFix [

	self useBaselineWithAnUnpinnedClap.
	self assert: (presenter hasFix: self unpinnedFinding)
]

{ #category : 'tests - fixes' }
StBaselinerPresenterTest >> testAFindingWithAFixShowsIt [

	self assert: (presenter hasFix: (presenter findingTable items detect: [ :each | each kind = #undeclaredName ]))
]

{ #category : 'tests - fixes' }
StBaselinerPresenterTest >> testAFindingWithoutFixDoesNotShowOne [

	presenter model: (self documentWithBaseline: 'spec baseline: ''Zork'' with: [ spec loads: #( ''Core'' ) ]').
	self deny: (presenter hasFix: (presenter findingTable items detect: [ :each | each kind = #projectWithoutRepository ]))
]

{ #category : 'tests - requirers' }
StBaselinerPresenterTest >> testAGroupIncludingTheSelectionIsBold [

	self useGraphGenerators.
	self selectElement: 'Generators'.
	self assert: (presenter elementTree displayBold value: (self elementNamed: 'GraphGenerators'))
]

{ #category : 'tests - menus' }
StBaselinerPresenterTest >> testALoadedPackageOffersToBrowseIt [

	self useBaseline: 'spec package: ''NewTools-Baseliner-UI'''.
	self assert: ((presenter menuFor: (presenter elementNamed: 'NewTools-Baseliner-UI')) menuGroups anySatisfy: [ :group |
		 group menuItems anySatisfy: [ :item | item name = 'Browse package NewTools-Baseliner-UI' ] ])
]

{ #category : 'tests - menus' }
StBaselinerPresenterTest >> testAPackageNotLoadedOffersNoPackageBrowse [

	self useBaseline: 'spec package: ''Not-A-Loaded-Package'''.
	self deny: ((presenter menuFor: (presenter elementNamed: 'Not-A-Loaded-Package')) menuGroups anySatisfy: [ :group |
		 group menuItems anySatisfy: [ :item | item name beginsWith: 'Browse package' ] ])
]

{ #category : 'tests - tree' }
StBaselinerPresenterTest >> testAPackageShowsNoVersion [

	self assert: (presenter labelOf: (self elementNamed: 'Core')) equals: 'Core'
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testAPresenterWithoutDocumentHasAPlainTitle [

	self assert: StBaselinerPresenter new windowTitle equals: 'Baseliner'
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testAProfileThatCannotBeReadShowsNoElement [

	presenter model: (self documentWithBaseline: 'spec package: ''X''. spec group: ''X'' with: #( ''A'' )').
	self assert: self packageNames isEmpty.
	self assert: (self findingKinds includes: #unreadableBaseline)
]

{ #category : 'tests - menus' }
StBaselinerPresenterTest >> testAProjectDeclaredWithBaselineHasCleaningAndDeclareWithProject [

	| actions |
	self useBaseline: 'spec baseline: ''Clap'' with: [ spec repository: ''github://o/clap:v1.0.0/src'' ]'.
	actions := presenter actionsFor: (presenter elementNamed: 'Clap').
	self assert: actions first key equals: 'Cleaning'.
	self assert: (actions first value value isKindOf: BslDeclareWithProject).
	self assert: actions first value value isRemovingPath.
	self assert: (actions anySatisfy: [ :each | each key = 'Declare with project:with: instead of baseline:with:' ])
]

{ #category : 'tests - menus' }
StBaselinerPresenterTest >> testAProjectNotLoadedOffersIceberg [

	self useBaseline: 'spec project: ''Zork'' with: [ spec className: ''BaselineOfZork''; repository: ''github://o/zork:v1.0.0'' ]'.
	self assert: ((presenter menuFor: (presenter elementNamed: 'Zork')) menuGroups anySatisfy: [ :group |
		 group menuItems anySatisfy: [ :item | item name = 'Open Iceberg' ] ])
]

{ #category : 'tests - tree' }
StBaselinerPresenterTest >> testAProjectNotOnAHostingServiceShowsNoVersion [

	self useBaseline: 'spec baseline: ''Clap'' with: [ spec repository: ''http://smalltalkhub.com/mc/o/Clap/main'' ]'.
	self assert: (presenter labelOf: (self elementNamed: 'Clap')) equals: 'Clap'
]

{ #category : 'tests - tree' }
StBaselinerPresenterTest >> testAProjectShowsItsBranch [

	self useBaseline: 'spec baseline: ''Clap'' with: [ spec repository: ''github://o/clap:dev/src'' ]'.
	self assert: (presenter labelOf: (self elementNamed: 'Clap')) equals: 'Clap (dev)'
]

{ #category : 'tests - tree' }
StBaselinerPresenterTest >> testAProjectShowsItsVersion [

	self assert: (presenter labelOf: (self elementNamed: 'Clap')) equals: 'Clap (v1.0.0)'
]

{ #category : 'tests - dependents' }
StBaselinerPresenterTest >> testAProjectWhoseBaselineIsLoadedIsNotMarkedWithoutDependents [

	self useLoadedClapDeclaring: ''.
	self assert: (presenter labelOf: (self elementNamed: 'Clap')) equals: 'Clap (v1.0.0)'
]

{ #category : 'tests - dependents' }
StBaselinerPresenterTest >> testAProjectWhoseBaselineIsNotLoadedIsMarkedWithoutDependents [

	presenter baselineEnvironment: self newBaselineEnvironment.
	self assert: (presenter labelOf: (self elementNamed: 'Clap')) equals: 'Clap (v1.0.0) [not loaded]'
]

{ #category : 'tests - tree' }
StBaselinerPresenterTest >> testAProjectWithoutRepositoryShowsNoVersion [

	self useBaseline: 'spec baseline: ''Clap''. spec package: ''Core'''.
	self assert: (presenter labelOf: (self elementNamed: 'Clap')) equals: 'Clap'
]

{ #category : 'tests - tree' }
StBaselinerPresenterTest >> testAProjectWithoutVersionShowsTheDefaultBranch [

	self useBaseline: 'spec baseline: ''Clap'' with: [ spec repository: ''github://o/clap/src'' ]'.
	self assert: (presenter labelOf: (self elementNamed: 'Clap')) equals: 'Clap (default branch)'
]

{ #category : 'tests - findings' }
StBaselinerPresenterTest >> testARequirementCycleIgnoredIsNoLongerListed [

	| finding |
	self useBaseline:
		'spec package: ''A'' with: [ spec requires: #( ''B'' ) ]. spec package: ''B'' with: [ spec requires: #( ''A'' ) ]'.
	finding := presenter shownFindings detect: [ :each | each kind = #requirementCycle ].
	[
		self assert: ((presenter otherActionsFor: finding) anySatisfy: [ :each | each key = 'Ignore alert' ]).
		((presenter otherActionsFor: finding) detect: [ :each | each key = 'Ignore alert' ]) value value.
		self deny: (presenter shownFindings anySatisfy: [ :each | each kind = #requirementCycle ]) ] ensure: [
		BslWrongFindings unmarkAllOf: presenter model baselineClassName ]
]

{ #category : 'tests - release' }
StBaselinerPresenterTest >> testActivatingAProjectOpensItsReleaser [

	| releases |
	self recordClapClone.
	self selectElement: 'Clap'.
	presenter elementTree doActivateSelected.
	releases := presenter application windows select: [ :each | each presenter isKindOf: StBaselinerReleasePresenter ].
	[ self assert: releases size equals: 1 ] ensure: [ releases do: [ :each | each close ] ]
]

{ #category : 'tests - all findings' }
StBaselinerPresenterTest >> testAllIsCheckedAtFirst [

	self assert: presenter allCheckBox state
]

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testAnActionAsksWhatItNeeds [

	| action transformation |
	action := (presenter actionsFor: (self elementNamed: 'UI')) detect: [ :each | each key = 'Rename...' ].
	transformation := SpWindowSimulateOpenModal
		                  value: [ :dialog |
			                  dialog presenter text: 'Kernel-UI'.
			                  dialog beOk ]
		                  during: [ action value value ].
	self assert: transformation description equals: 'Rename the package ''UI'' to ''Kernel-UI'''
]

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testAnActionWithoutInputGivesItsTransformation [

	| action |
	action := (presenter actionsFor: (self elementNamed: 'UI')) detect: [ :each | each key = 'Remove the requirement on ''Core''' ].
	self assert: action value value description equals: 'Remove the requirement of ''UI'' on ''Core'''
]

{ #category : 'tests - dependents' }
StBaselinerPresenterTest >> testAnElementOfTheBaselineHasNoBackground [

	self useStylesOfTheBaseliner.
	self useLoadedClapDeclaring: 'spec baseline: ''Zork'' with: [ spec repository: ''github://o/zork:v2.0.0/src'' ]'.
	presenter dependentsCheckBox state: true.
	self assert: (presenter backgroundColorOf: (presenter elementTree itemAtPath: (presenter elementPathOf: 'Clap'))) isNil
]

{ #category : 'tests - findings' }
StBaselinerPresenterTest >> testAnUnloadedPackageMarkedAsNotRelevantIsNotListed [

	| organizer finding |
	organizer := PackageOrganizer new.
	organizer ensurePackage: 'Core'.
	presenter codeOrganizer: organizer.
	finding := presenter findingTable items detect: [ :each | each kind = #unloadedPackage and: [ each subject = 'UI' ] ].
	[
		((presenter otherActionsFor: finding) detect: [ :each | each key = 'Mark as not relevant' ]) value value.
		self deny: (presenter findingTable items includes: finding).
		presenter validateBaseline.
		self deny: (presenter findingTable items anySatisfy: [ :each | each kind = #unloadedPackage and: [ each subject = 'UI' ] ]) ]
		ensure: [ StBaselinerPresenter irrelevantUnloadedPackages removeKey: presenter model baselineClassName ifAbsent: [ ] ]
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testAnotherProfileIsWarned [

	self useBaselineWithAGemStoneFinding.
	self assert: presenter profileWarningLabel label isEmpty.
	presenter profileList selectItem: (self profileNamed: 'gemstone').
	self assert: (presenter profileWarningLabel label includesSubstring: 'gemstone').
	presenter profileList selectItem: BslProfile current.
	self assert: presenter profileWarningLabel label isEmpty
]

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testApplyingATransformationShowsTheChangedMethod [

	presenter applyTransformation: (BslAddPackage name: 'Model').
	self assert: presenter sourceCode text asString equals: (presenter model sourceOf: #baseline:) asString
]

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testApplyingATransformationUpdatesTheTreeAndTheFindings [

	presenter applyTransformation: (BslAddPackage name: 'Model').
	self assert: self packageNames equals: #( 'Core' 'UI' 'Model' ).
	self deny: (self findingKinds includes: #undeclaredName)
]

{ #category : 'tests - editing' }
StBaselinerPresenterTest >> testApplyingWritesTheChangeToTheBaselineClassAtOnce [

	self useDocumentOnClass.
	presenter applyTransformation: (BslAddPackage name: 'Model').
	self assert: ((presenter model origin baselineClass >> #baseline:) sourceCode includesSubstring: 'spec package: ''Model''').
	self assert: presenter undoButton isEnabled
]

{ #category : 'tests - tags' }
StBaselinerPresenterTest >> testChangingTheTagCancelledChangesNothing [

	| transformation |
	self recordClapTags.
	transformation := nil.
	SpWindowSimulateOpenModal
		value: [ :dialog | dialog close ]
		during: [ transformation := presenter changeTagTransformationFor: (self elementNamed: 'Clap') ].
	self assert: transformation isNil
]

{ #category : 'tests - tags' }
StBaselinerPresenterTest >> testChangingTheTagOfAProjectNotClonedChangesNothing [

	presenter repositoryAccess: BslRecordedRepositoryAccess new.
	self assert: (presenter changeTagTransformationFor: (self elementNamed: 'Clap')) isNil
]

{ #category : 'tests - tags' }
StBaselinerPresenterTest >> testChangingTheTagOffersTheFiveMostRecentTags [

	| offered |
	self recordClapTags.
	offered := nil.
	SpWindowSimulateOpenModal
		value: [ :dialog |
			offered := dialog presenter items asArray.
			dialog close ]
		during: [ presenter changeTagTransformationFor: (self elementNamed: 'Clap') ].
	self assert: offered equals: #( 'v2.0.0' 'v1.3.0' 'release' 'v1.2.0' 'v1.1.0' )
]

{ #category : 'tests - tags' }
StBaselinerPresenterTest >> testChangingTheTagPinsTheChosenTag [

	self recordClapTags.
	presenter applyTransformation: (self chooseTag: 'v1.3.0').
	self assert: (self elementNamed: 'Clap') referencedSpec repositoryDescriptions asArray equals: #( 'github://o/clap:v1.3.0' )
]

{ #category : 'tests - all findings' }
StBaselinerPresenterTest >> testCheckingAllAgainShowsEveryFinding [

	presenter selectElementNamed: 'Clap'.
	presenter allCheckBox state: false.
	presenter allCheckBox state: true.
	self assert: self findingKinds equals: #( #undeclaredName )
]

{ #category : 'tests - dependents' }
StBaselinerPresenterTest >> testCheckingDependentsExpandsTheDependencies [

	self useLoadedClapDeclaring: 'spec baseline: ''Zork'' with: [ spec repository: ''github://o/zork:v2.0.0/src'' ]'.
	presenter open.
	[
		presenter dependentsCheckBox state: true.
		self assert: (presenter elementTree isExpanded: (presenter elementPathOf: 'Clap')) ] ensure: [
		presenter withWindowDo: [ :window | window close ] ]
]

{ #category : 'tests - findings' }
StBaselinerPresenterTest >> testCheckingUnusedOnDiskLooksForThem [

	presenter unusedOnDiskCheckBox state: true.
	self assert: (presenter checks anySatisfy: [ :each | each isKindOf: BslUnusedPackageOnDiskCheck ])
]

{ #category : 'tests - menus' }
StBaselinerPresenterTest >> testCleaningAProjectDeclaredWithProjectOnlyRemovesTheSourceFolder [

	| actions |
	self useBaseline:
		'spec project: ''Clap'' with: [ spec className: ''BaselineOfClap''; repository: ''github://o/clap:v1.0.0/src'' ]'.
	actions := presenter actionsFor: (presenter elementNamed: 'Clap').
	self assert: actions first key equals: 'Cleaning'.
	self assert: (actions first value value isKindOf: BslRemoveRepositoryPath).
	self deny: (actions anySatisfy: [ :each | each key beginsWith: 'Declare with project:with:' ])
]

{ #category : 'tests - menus' }
StBaselinerPresenterTest >> testCleaningAppliesToEveryDeclarationOfTheSameBaselineClass [

	| cleaning changes |
	self useBaseline: 'spec baseline: ''Clap'' with: [ spec repository: ''github://o/clap:v1.0.0/src'' ].
	spec project: ''Clap Tests'' copyFrom: ''Clap'' with: [ spec loads: #( ''Tests'' ) ].
	spec project: ''ClapCore'' with: [ spec className: ''BaselineOfClap''; repository: ''github://o/clap:v1.0.0/src'' ]'.
	cleaning := ((presenter actionsFor: (presenter elementNamed: 'Clap Tests')) detect: [ :each | each key = 'Cleaning' ]) value
		            value.
	self assert: (cleaning transformations collect: [ :each | each class ] as: Array) equals: {
		BslDeclareWithProject.
		BslRemoveRepositoryPath }.
	changes := cleaning changesIn: presenter model.
	self deny: (changes first newSource includesSubstring: '/src').
	self deny: (changes first newSource includesSubstring: 'baseline: ''Clap''')
]

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testCleaningOffersTheVersionsButTheOldest [

	presenter model: (self documentWithBaseline:
		 'spec package: ''Core''. spec for: #''pharo12.x'' do: [ spec package: ''Core-P12'' ]. spec for: #( #''pharo6.x'' #''pharo7.x'' ) do: [ spec package: ''Core-Old'' ]').
	self assert: presenter pharoVersionsToKeep equals: #( #'pharo7.x' #'pharo12.x' )
]

{ #category : 'tests - clones' }
StBaselinerPresenterTest >> testCloningTheProjectOfAFindingClonesItsRepository [

	self useBaselineWithAnUnpinnedClap.
	presenter repositoryAccess beNotCloned: 'github://o/clap'.
	presenter cloneRepositoryOf: (presenter projectOfFinding: self unpinnedFinding).
	self assert: (presenter repositoryAccess isCloned: 'github://o/clap')
]

{ #category : 'tests - dependents' }
StBaselinerPresenterTest >> testDependentsMarkADependencyNotLoaded [

	self useLoadedClapDeclaring: 'spec baseline: ''Zork'' with: [ spec repository: ''github://o/zork:v2.0.0/src'' ]'.
	presenter dependentsCheckBox state: true.
	self assert: (presenter labelOf: self clapChildren first) equals: 'Zork (v2.0.0) [not loaded]'
]

{ #category : 'tests - dependents' }
StBaselinerPresenterTest >> testDependentsMarkAProjectOfTheBaselineNotLoaded [

	presenter baselineEnvironment: self newBaselineEnvironment.
	presenter dependentsCheckBox state: true.
	self assert: (presenter labelOf: (self elementNamed: 'Clap')) equals: 'Clap (v1.0.0) [not loaded]'
]

{ #category : 'tests - dependents' }
StBaselinerPresenterTest >> testDependentsShowTheProjectsOfTheBaselineOfAProject [

	self useLoadedClapDeclaring: 'spec baseline: ''Zork'' with: [ spec repository: ''github://o/zork:v2.0.0/src'' ]'.
	presenter dependentsCheckBox state: true.
	self assert: (self clapChildren collect: [ :each | each name ] as: Array) equals: #( 'Zork' )
]

{ #category : 'tests - requirers' }
StBaselinerPresenterTest >> testDoubleClickingARequirerSelectsItInTheTree [

	self useGraphGenerators.
	self selectElement: 'PolyMath'.
	presenter requirerList doubleClickAtIndex: 1.
	self assert: presenter selectedElementName equals: 'Generators'
]

{ #category : 'tests - filter' }
StBaselinerPresenterTest >> testEmptyFilterShowsEveryElement [

	presenter filterInput text: 'co'.
	presenter filterInput text: ''.
	self assert: ((presenter childrenOf: #packages) collect: [ :each | each name ]) asArray equals: #( 'Core' 'UI' )
]

{ #category : 'tests - filter' }
StBaselinerPresenterTest >> testFilterKeepsOnlyTheElementsWhoseNameMatches [

	presenter filterInput text: 'co'.
	self assert: ((presenter childrenOf: #packages) collect: [ :each | each name ]) asArray equals: #( 'Core' ).
	self assert: (presenter childrenOf: #projects) isEmpty.
	self assert: (presenter childrenOf: #groups) isEmpty
]

{ #category : 'tests - findings' }
StBaselinerPresenterTest >> testFlushMarksIsDisabledWithoutMarks [

	self useBaseline: 'spec group: ''G'' with: #()'.
	BslWrongFindings unmarkAllOf: presenter model baselineClassName.
	presenter validateBaseline.
	self deny: presenter flushMarksButton isEnabled
]

{ #category : 'tests - findings' }
StBaselinerPresenterTest >> testFlushMarksShowsTheMarkedFindingsAgain [

	| finding |
	self useBaseline: 'spec group: ''G'' with: #()'.
	finding := presenter shownFindings detect: [ :each | each kind = #emptyGroup ].
	[
		BslWrongFindings mark: finding of: presenter model baselineClassName.
		presenter validateBaseline.
		self deny: (presenter shownFindings anySatisfy: [ :each | each kind = #emptyGroup ]).
		self assert: presenter flushMarksButton isEnabled.
		self assert: presenter flushMarksButton label equals: 'Flush marks (1)'.
		presenter flushMarksButton performAction.
		self assert: (presenter shownFindings anySatisfy: [ :each | each kind = #emptyGroup ]).
		self deny: presenter flushMarksButton isEnabled ] ensure: [ BslWrongFindings unmarkAllOf: presenter model baselineClassName ]
]

{ #category : 'tests - findings' }
StBaselinerPresenterTest >> testOnlyAnUnloadedPackageCanBeMarkedAsNotRelevant [

	self useBaselineWithAnUnpinnedClap.
	(presenter otherActionsFor: self unpinnedFinding) do: [ :each | self deny: each key equals: 'Mark as not relevant' ]
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testOnlyTheSelectedProfileIsValidated [

	self useBaselineWithAGemStoneFinding.
	self deny: (presenter report findings anySatisfy: [ :each | each kind = #undeclaredName ]).
	presenter profileList selectItem: (self profileNamed: 'gemstone').
	self assert: (presenter report findings anySatisfy: [ :each | each kind = #undeclaredName ])
]

{ #category : 'tests - opening' }
StBaselinerPresenterTest >> testOpeningFromTheImageChangesNothingWhenCancelled [

	| document |
	document := presenter model.
	SpWindowSimulateOpenModal value: [ :dialog | dialog close ] during: [ presenter openFromImage ].
	self assert: presenter model identicalTo: document
]

{ #category : 'tests - opening' }
StBaselinerPresenterTest >> testOpeningFromTheImageOffersTheBaselines [

	| items |
	SpWindowSimulateOpenModal
		value: [ :dialog |
			items := dialog presenter itemsList items.
			dialog close ]
		during: [ presenter openFromImage ].
	self assert: (items includes: BaselineOfMetacello).
	self assert: (items allSatisfy: [ :each | each inheritsFrom: BaselineOf ])
]

{ #category : 'tests - opening' }
StBaselinerPresenterTest >> testOpeningFromTheImageShowsTheChosenBaseline [

	SpWindowSimulateOpenModal
		value: [ :dialog |
			dialog presenter searchValue: 'BaselineOfMetacello'.
			dialog beOk.
			dialog close ]
		during: [ presenter openFromImage ].
	self assert: presenter model baselineClassName equals: #BaselineOfMetacello.
	self assert: presenter model origin baselineClass identicalTo: BaselineOfMetacello
]

{ #category : 'tests - release' }
StBaselinerPresenterTest >> testOpeningTheReleaserOfAProjectNotFoundOpensNothing [

	self useBaseline: 'spec baseline: ''NoSuchProject'' with: [ spec repository: ''github://o/nosuchproject/src'' ]'.
	presenter repositoryAccess: BslRecordedRepositoryAccess new.
	self assert: (self openReleaserOf: 'NoSuchProject') isNil
]

{ #category : 'tests - release' }
StBaselinerPresenterTest >> testOpeningTheReleaserOfAProjectReleasesTheBaselineOfItsClone [

	| release |
	self recordClapClone.
	release := self openReleaserOf: 'Clap'.
	self assert: release model root name equals: 'Clap'.
	self assert: release model root projectUrl equals: 'github://o/clap'.
	self assert: release model document baselineClassName equals: 'BaselineOfClap'
]

{ #category : 'tests - release' }
StBaselinerPresenterTest >> testOpeningTheReleaserOfAProjectWithoutCloneReleasesItsBaselineInTheImage [

	| release |
	self useBaseline: 'spec baseline: ''Metacello'' with: [ spec repository: ''github://o/metacello:v1.0.0/src'' ]'.
	presenter repositoryAccess: BslRecordedRepositoryAccess new.
	release := self openReleaserOf: 'Metacello'.
	self assert: release model document origin baselineClass identicalTo: BaselineOfMetacello
]

{ #category : 'tests - editing' }
StBaselinerPresenterTest >> testRefreshAfterAChangeShowsIt [

	self useDocumentOnClass.
	presenter applyTransformation: (BslAddPackage name: 'Model').
	presenter refresh.
	self assert: (((presenter elementsIn: #packages) collect: [ :each | each name ]) includes: 'Model')
]

{ #category : 'tests - refresh' }
StBaselinerPresenterTest >> testRefreshIsTheRightmostButtonOfTheToolbar [

	self assert: presenter toolbar rightItems last label equals: 'Refresh'
]

{ #category : 'tests - refresh' }
StBaselinerPresenterTest >> testRefreshReadsTheBaselineClassAgain [

	| baselineClass |
	self useDocumentOnClass.
	baselineClass := presenter model origin baselineClass.
	baselineClass
		compile: (BslBaselineDocument baselineMethodDeclaring: 'spec package: ''Extra''')
		classified: #baselines
		withStamp: nil
		notifying: nil
		logSource: false.
	presenter refresh.
	self assert: ((presenter elementsIn: #packages) collect: [ :each | each name ]) equals: #( 'Extra' )
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testReleaseOpensTheReleaseWindowOnTheBaseline [

	| release |
	release := presenter openReleaseWith: BslRecordedRepositoryAccess new.
	[
		self assert: release model root name equals: 'Probe'.
		self
			assert: release model root stateText
			equals:
			'not ready: no Iceberg repository of this image holds BaselineOfProbe: a release needs the clone of its repository to fetch, commit, create versions and push. Clone its repository in Iceberg, or add the clone you have.' ]
		ensure: [ release withWindowDo: [ :window | window close ] ]
]

{ #category : 'tests - release' }
StBaselinerPresenterTest >> testReleasingWithoutUnsavedChangesAsksNothing [

	| asked |
	presenter repositoryAccess: BslRecordedRepositoryAccess new.
	asked := false.
	SpWindowSimulateOpenModal
		value: [ :dialog |
			asked := true.
			dialog close ]
		during: [ presenter openRelease window close ].
	self deny: asked
]

{ #category : 'tests - menus' }
StBaselinerPresenterTest >> testRemovingTheSourceFolderAppliesToEveryDeclarationOfTheSameBaselineClass [

	| removal |
	self useBaseline:
		'spec project: ''Clap'' with: [ spec className: ''BaselineOfClap''; repository: ''github://o/clap:v1.0.0/src'' ].
	spec project: ''ClapCore'' with: [ spec className: ''BaselineOfClap''; repository: ''github://o/clap:v1.0.0/src'' ]'.
	removal := ((presenter actionsFor: (presenter elementNamed: 'Clap')) detect: [ :each |
		            each key = 'Remove the source folder from the repository' ]) value value.
	self assert: (removal transformations collect: [ :each | each project ] as: Array) equals: #( 'Clap' 'ClapCore' )
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testSelectingAFindingShowsItsLocation [

	| finding |
	finding := presenter findingTable items detect: [ :each | each kind = #undeclaredName ].
	presenter findingTable selectItem: finding.
	self assert: presenter sourceCode selectionInterval equals: finding location interval
]

{ #category : 'tests - requirers' }
StBaselinerPresenterTest >> testSelectingAPackageNobodyNeedsListsNoRequirer [

	self useGraphGenerators.
	self selectElement: 'Generators-Tests'.
	self assert: presenter requirerList items isEmpty
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testSelectingAProfileShowsItsElements [

	presenter profileList selectItem: (self profileNamed: 'gemstone').
	self assert: self packageNames equals: #( 'Core' 'UI' 'Core-GemStone' )
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testSelectingAProfileShowsItsFindings [

	self useBaselineWithAGemStoneFinding.
	presenter profileList selectItem: (self profileNamed: 'gemstone').
	self assert: self findingKinds equals: #( #undeclaredName )
]

{ #category : 'tests - requirers' }
StBaselinerPresenterTest >> testSelectingAProjectListsThePackagesAndGroupsNeedingIt [

	self useGraphGenerators.
	self selectElement: 'PolyMath'.
	self
		assert: self requirerLines
		equals:
			#( 'Generators (requires it)' 'Generators-Examples → Generators' 'Generators-Tests → Generators'
			   'GraphGenerators → Generators' 'full → GraphGenerators → Generators' )
]

{ #category : 'tests - requirers' }
StBaselinerPresenterTest >> testSelectingARequirerShowsItsDeclarationAndKeepsTheList [

	| chains |
	self useGraphGenerators.
	self selectElement: 'PolyMath'.
	chains := presenter requirerList items.
	presenter requirerList selectIndex: 1.
	self assert: presenter requirerList items equals: chains.
	self assert: presenter requirerList selectedIndex equals: 1.
	self assert: presenter selectedElementName equals: 'PolyMath'.
	self assert: (presenter sourceCode selectedText beginsWith: 'package: ''Generators''')
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testSelectingAnElementSelectsItInTheTree [

	self selectElement: 'UI'.
	self assert: presenter elementTree selectedItem name equals: 'UI'
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testSelectingAnElementShowsItsDeclaration [

	| document location |
	document := presenter model.
	location := (document declarationsNamed: 'UI' in: BslProfile current) first location.
	self selectElement: 'UI'.
	self assert: presenter sourceCode text asString equals: (document sourceOf: location selector) asString.
	self assert: presenter sourceCode selectionInterval equals: location interval
]

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testTheActionsOfACategory [

	self
		assert: ((presenter actionsFor: #packages) collect: [ :each | each key ] as: Array)
		equals: #( 'Add a package...' 'Clean the old Pharo versions...' ).
	#( #projects #groups ) do: [ :each |
		self assert: (presenter actionsFor: each) last key equals: 'Clean the old Pharo versions...' ]
]

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testTheActionsOfAGroup [

	self
		assert: ((presenter actionsFor: (self elementNamed: 'default')) collect: [ :each | each key ] as: Array)
		equals: #( 'Add a member...' 'Remove the member ''UI''' 'Remove the group' )
]

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testTheActionsOfAPackage [

	self
		assert: ((presenter actionsFor: (self elementNamed: 'UI')) collect: [ :each | each key ] as: Array)
		equals: #( 'Rename...' 'Add a requirement...' 'Remove the requirement on ''Core''' 'Remove the requirement on ''Model'''
			   'Remove the package' )
]

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testTheActionsOfAProject [

	self
		assert: ((presenter actionsFor: (self elementNamed: 'Clap')) collect: [ :each | each key ] as: Array)
		equals: #( 'Cleaning' 'Set the repository...' 'Declare with project:with: instead of baseline:with:' 'Change the version...' 'Groups to load...' 'Remove the project' )
]

{ #category : 'tests - all findings' }
StBaselinerPresenterTest >> testTheAllCheckBoxIsRightOfTheSummary [

	| findingsColumn |
	findingsColumn := presenter layout children second children second.
	self assert: (findingsColumn children first children collect: [ :each | each ] as: Array) equals: {
		presenter summaryLabel.
		presenter allCheckBox.
		presenter flushMarksButton }
]

{ #category : 'tests - browsing' }
StBaselinerPresenterTest >> testTheBaselineClassOfTheImageIsTheClassNamedLikeTheBaseline [

	presenter model: (BslBaselineDocument onClass: BaselineOfPharo).
	self assert: presenter imageBaselineClass identicalTo: BaselineOfPharo
]

{ #category : 'tests - world menu' }
StBaselinerPresenterTest >> testTheBaselineEditorAndTheReleaserComeJustAfterTheGitRepositoriesBrowser [

	| labels start |
	labels := self sourcesMenuLabels.
	start := labels indexOf: 'Git Repositories Browser'.
	self assert: (labels copyFrom: start to: start + 2) equals: #( 'Git Repositories Browser' 'Baseline Editor' 'Releaser' )
]

{ #category : 'tests - dependents' }
StBaselinerPresenterTest >> testTheBaselineLabelNamesTheBaselineClass [

	self assert: presenter baselineLabel label equals: presenter model baselineClassName
]

{ #category : 'tests - edit baseline' }
StBaselinerPresenterTest >> testTheBaselineOfADependencyIsItsClassInTheImage [

	| environment |
	environment := self newBaselineEnvironment.
	self
		baseline: 'Clap'
		declaring: 'spec baseline: ''Zork'' with: [ spec repository: ''github://o/zork:v2.0.0/src'' ]'
		in: environment.
	self baseline: 'Zork' declaring: 'spec package: ''Zork-Core''' in: environment.
	presenter baselineEnvironment: environment.
	presenter dependentsCheckBox state: true.
	self assert: (presenter baselineClassOfProject: self clapChildren first) identicalTo: (environment at: #BaselineOfZork)
]

{ #category : 'tests - edit baseline' }
StBaselinerPresenterTest >> testTheBaselineOfAProjectIsItsClassInTheImage [

	self useLoadedClapDeclaring: 'spec package: ''Clap-Core'''.
	self
		assert: (presenter baselineClassOfProject: (self elementNamed: 'Clap'))
		identicalTo: (presenter baselineEnvironment at: #BaselineOfClap)
]

{ #category : 'tests - dependents' }
StBaselinerPresenterTest >> testTheCheckBoxesAreAboveTheTreeAndTheFilterBelow [

	| treeColumn |
	treeColumn := presenter layout children second children first children first.
	self assert: (treeColumn children first children collect: [ :each | each ] as: Array) equals: {
			presenter dependentsCheckBox.
			presenter unusedOnDiskCheckBox }.
	self assert: treeColumn children second identicalTo: presenter baselineLabel.
	self assert: treeColumn children third identicalTo: presenter elementTree.
	self assert: treeColumn children fourth identicalTo: presenter filterInput
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testTheCodeIsComparedUnderTheProfileOfTheImage [
	"The packages of the fixture are not loaded: level 2 says so"

	self deny: (self findingKinds includes: #unloadedPackage).
	presenter codeOrganizer: self packageOrganizer.
	self assert: (self findingKinds includes: #unloadedPackage)
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testTheCodeIsNotComparedUnderAnotherProfile [

	self useBaselineWithAGemStoneFinding.
	presenter codeOrganizer: self packageOrganizer.
	presenter profileList selectItem: (self profileNamed: 'gemstone').
	self deny: (self findingKinds includes: #unloadedPackage).
	self assert: (presenter summaryLabel label endsWith: '(level 1)')
]

{ #category : 'tests - browsing' }
StBaselinerPresenterTest >> testTheDeclarationToBrowseIsTheMethodDeclaringTheSelectedElement [

	self selectElement: 'Core'.
	self assert: presenter selectedDeclarationSelector equals: #baseline:
]

{ #category : 'tests - selection' }
StBaselinerPresenterTest >> testTheDefaultIsSelectedWhenTheSelectedElementGoesAway [

	self selectElement: 'UI'.
	presenter applyTransformation: (BslRemovePackage name: 'UI').
	self assert: presenter elementTree selectedItem name equals: 'Clap'
]

{ #category : 'tests - requirers' }
StBaselinerPresenterTest >> testTheDirectRequirersOfTheSelectionAreBold [

	self useGraphGenerators.
	self selectElement: 'PolyMath'.
	self assert: (presenter elementTree displayBold value: (self elementNamed: 'Generators')).
	self deny: (presenter elementTree displayBold value: (self elementNamed: 'Generators-Tests'))
]

{ #category : 'tests - requirers' }
StBaselinerPresenterTest >> testTheElementsNotNeedingTheSelectionAreNotHighlighted [

	self useGraphGenerators.
	self selectElement: 'PolyMath'.
	self deny: (presenter elementTree displayBold value: (self elementNamed: 'Graph')).
	self deny: (presenter elementTree displayItalic value: (self elementNamed: 'Graph'))
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testTheErrorsComeFirst [

	presenter model: (self documentWithBaseline: 'spec author: ''me''. spec package: ''UI'' with: [ spec requires: #( ''Model'' ) ]').
	self assert: self findingKinds equals: #( #undeclaredName #obsoleteMetacelloAPI )
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testTheFindingsAreShown [

	self assert: (self findingKinds includes: #undeclaredName)
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testTheFindingsAreThoseOfTheSelectedProfile [

	self useBaselineWithAGemStoneFinding.
	presenter profileList selectItem: (self profileNamed: 'pharo15').
	self assert: presenter findingTable items isEmpty
]

{ #category : 'tests - dependent findings' }
StBaselinerPresenterTest >> testTheFindingsDoNotDependOnTheSelectionByDefault [

	self selectElement: 'Core'.
	self assert: self findingKinds equals: #( #undeclaredName )
]

{ #category : 'tests - selection' }
StBaselinerPresenterTest >> testTheFirstProjectIsSelected [

	self assert: presenter elementTree selectedItem name equals: 'Clap'
]

{ #category : 'tests - selection' }
StBaselinerPresenterTest >> testTheFirstProjectIsStillSelectedOnceTheWindowIsOpen [
	"The Morphic tree loses a nested path selected before it is opened with its roots expanded (Spec bug, see StBaselinerPresenter>>connectPresenters)"

	| window |
	window := presenter open.
	[ self assert: presenter elementTree selectedItem name equals: 'Clap' ] ensure: [ window close ]
]

{ #category : 'tests - requirers' }
StBaselinerPresenterTest >> testTheIndirectRequirersOfTheSelectionAreItalic [

	self useGraphGenerators.
	self selectElement: 'PolyMath'.
	self assert: (presenter elementTree displayItalic value: (self elementNamed: 'Generators-Tests')).
	self assert: (presenter elementTree displayItalic value: (self elementNamed: 'full')).
	self deny: (presenter elementTree displayItalic value: (self elementNamed: 'Generators'))
]

{ #category : 'tests - browsing' }
StBaselinerPresenterTest >> testTheMenuOfABaselineNotInTheImageDoesNotBrowse [

	self selectElement: 'Core'.
	self deny: (self menuItemNames anySatisfy: [ :each | each beginsWith: 'Browse' ])
]

{ #category : 'tests - menus' }
StBaselinerPresenterTest >> testTheMenuOfAFindingEndsWithTheToolsOnTheBaseline [

	| names |
	self useBaselineWithAnUnpinnedClap.
	names := (presenter findingMenuFor: self unpinnedFinding) menuGroups last menuItems collect: [ :each | each name ] as: Array.
	self assert: names first equals: 'Analyse the dependencies of the baseline'.
	names allButFirst do: [ :each | self assert: (each beginsWith: 'Browse ') ]
]

{ #category : 'tests - clones' }
StBaselinerPresenterTest >> testTheMenuOfAFindingNotOnAProjectOffersNoClone [

	self
		assert: (self findingMenuItemNames: (presenter findingTable items detect: [ :each | each kind = #undeclaredName ]))
		equals: #( 'Add the package ''Model''' 'Remove the requirement of ''UI'' on ''Model''' )
]

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testTheMenuOfAFindingOffersItsFixes [

	| finding |
	finding := presenter findingTable items detect: [ :each | each kind = #undeclaredName ].
	self
		assert: ((presenter findingMenuFor: finding) menuGroups second menuItems collect: [ :each | each name ] as: Array)
		equals: #( 'Add the package ''Model''' 'Remove the requirement of ''UI'' on ''Model''' )
]

{ #category : 'tests - clones' }
StBaselinerPresenterTest >> testTheMenuOfAFindingOnAClonedProjectOffersToUpdateItAndPinIt [

	self useBaselineWithAnUnpinnedClap.
	self assert: self findingMenuItemNames equals: #( 'Update the clone of github://o/clap' 'Pin Clap to a recent version...' )
]

{ #category : 'tests - clones' }
StBaselinerPresenterTest >> testTheMenuOfAFindingOnAProjectNotClonedOffersToCloneIt [

	self useBaselineWithAnUnpinnedClap.
	presenter repositoryAccess beNotCloned: 'github://o/clap'.
	self assert: self findingMenuItemNames equals: #( 'Clone github://o/clap' )
]

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testTheMenuOfAFindingStartsWithExplain [

	| finding |
	finding := presenter findingTable items detect: [ :each | each kind = #undeclaredName ].
	self
		assert: ((presenter findingMenuFor: finding) menuGroups first menuItems collect: [ :each | each name ] as: Array)
		equals: #( 'Explain' )
]

{ #category : 'tests - edit baseline' }
StBaselinerPresenterTest >> testTheMenuOfALoadedProjectEditsItsBaseline [

	self useLoadedClapDeclaring: 'spec package: ''Clap-Core'''.
	self selectElement: 'Clap'.
	self assert: (self menuItemNames includes: 'Edit baseline')
]

{ #category : 'tests - doits' }
StBaselinerPresenterTest >> testTheMenuOfAMissingDoItOfABaselineNotLoadedOnlyRemovesIt [

	presenter model: (self documentWithBaseline: 'spec package: ''UI'' with: [ spec postLoadDoIt: #registerTools ]').
	self
		assert: (self findingMenuItemNames: self missingDoItFinding)
		equals: #( 'Remove the post load doit #registerTools of ''UI''' )
]

{ #category : 'tests - doits' }
StBaselinerPresenterTest >> testTheMenuOfAMissingDoItRemovesItOrDefinesTheMethod [

	self useLoadedBaselineDeclaring: 'spec package: ''UI'' with: [ spec postLoadDoIt: #registerTools ]'.
	self
		assert: (self findingMenuItemNames: self missingDoItFinding)
		equals: #( 'Remove the post load doit #registerTools of ''UI''' 'Define the method #registerTools' )
]

{ #category : 'tests - edit baseline' }
StBaselinerPresenterTest >> testTheMenuOfAPackageDoesNotEditABaseline [

	self useLoadedClapDeclaring: 'spec package: ''Clap-Core'''.
	self selectElement: 'Core'.
	self deny: (self menuItemNames includes: 'Edit baseline')
]

{ #category : 'tests - release' }
StBaselinerPresenterTest >> testTheMenuOfAPackageDoesNotOpenAReleaser [

	self selectElement: 'Core'.
	self deny:
		((presenter elementMenu menuGroups flatCollect: [ :each | each menuItems ]) anySatisfy: [ :each | each name = 'Open Releaser' ])
]

{ #category : 'tests - edit baseline' }
StBaselinerPresenterTest >> testTheMenuOfAProjectNotLoadedDoesNotEditItsBaseline [

	presenter baselineEnvironment: self newBaselineEnvironment.
	self selectElement: 'Clap'.
	self deny: (self menuItemNames includes: 'Edit baseline')
]

{ #category : 'tests - release' }
StBaselinerPresenterTest >> testTheMenuOfAProjectOpensItsReleaser [

	self selectElement: 'Clap'.
	self
		assert: (presenter elementMenu menuGroups last menuItems collect: [ :each | each name ] as: Array)
		equals: #( 'Open Releaser' )
]

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testTheMenuOfAProjectSetsTheGroupsToLoad [

	self selectElement: 'Clap'.
	self assert: (self menuItemNames includes: 'Groups to load...')
]

{ #category : 'tests - requirers' }
StBaselinerPresenterTest >> testTheMenuOfARequirerIsTheMenuOfItsElement [

	| names |
	self useGraphGenerators.
	self selectElement: 'PolyMath'.
	presenter requirerList selectIndex: 1.
	names := presenter requirerMenu menuGroups flatCollect: [ :each | each menuItems collect: [ :item | item name ] ].
	self selectElement: 'Generators'.
	self
		assert: names
		equals: (presenter elementMenu menuGroups flatCollect: [ :each | each menuItems collect: [ :item | item name ] ])
]

{ #category : 'tests - browsing' }
StBaselinerPresenterTest >> testTheMenuOfAnElementBrowsesTheBaselineClass [

	presenter model: (BslBaselineDocument onClass: BaselineOfPharo).
	presenter elementTree selectPath: #( 2 ).
	self assert: (self menuItemNames includes: 'Browse BaselineOfPharo')
]

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testTheMenuOfTheProjectsRemovesTheRepositoryPaths [

	presenter elementTree selectPath: { (presenter categories indexOf: #projects) }.
	self assert: (self menuItemNames includes: 'Remove the source directory from the GitHub and GitLab repositories')
]

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testThePreviewAppliesTheTransformationWhenAccepted [

	SpWindowSimulateOpenModal value: [ :dialog | dialog beOk ] during: [ presenter previewAndApply: (BslAddPackage name: 'Model') ].
	self assert: self packageNames equals: #( 'Core' 'UI' 'Model' )
]

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testThePreviewChangesNothingWhenCancelled [

	SpWindowSimulateOpenModal value: [ :dialog | dialog close ] during: [ presenter previewAndApply: (BslAddPackage name: 'Model') ].
	self deny: presenter model canUndo
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testTheProfilesAreThoseOfTheDocument [

	self assert: presenter profileList items asArray equals: presenter model profiles asArray.
	self assert: presenter profileList selectedItem equals: BslProfile current
]

{ #category : 'tests - clones' }
StBaselinerPresenterTest >> testTheProjectOfAFindingIsTheProjectItIsAbout [

	self useBaselineWithAnUnpinnedClap.
	self assert: (presenter projectOfFinding: self unpinnedFinding) name equals: 'Clap'
]

{ #category : 'tests - selection' }
StBaselinerPresenterTest >> testTheSelectedElementIsShown [

	self assert: (presenter sourceCode text asString includesSubstring: 'spec baseline: ''Clap''')
]

{ #category : 'tests - selection' }
StBaselinerPresenterTest >> testTheSelectedElementStaysSelectedAfterAnEdit [

	self selectElement: 'UI'.
	presenter applyTransformation: (BslAddPackage name: 'Model').
	self assert: presenter elementTree selectedItem name equals: 'UI'
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testTheSourceIsStyledAsAMethodOfABaseline [

	self deny: presenter sourceCode isScripting.
	self assert: presenter sourceCode behavior equals: BaselineOf
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testTheSummaryCountsTheFindings [

	presenter model: (self documentWithBaseline: 'spec author: ''me''. spec package: ''UI'' with: [ spec requires: #( ''Model'' ) ]').
	self assert: presenter summaryLabel label equals: '1 error, 1 warning, 0 infos (level 1)'
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testTheSummaryCountsTheFindingsOfTheSelectedProfile [

	self useBaselineWithAGemStoneFinding.
	presenter profileList selectItem: (self profileNamed: 'gemstone').
	presenter profileList selectItem: (self profileNamed: 'pharo15').
	self assert: presenter summaryLabel label equals: 'No finding (level 1)'
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testTheSummaryOfACleanBaseline [

	presenter model: (BslBaselineDocument onTonelString: self fixtureTonel).
	self assert: presenter summaryLabel label equals: 'No finding (level 1)'
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testTheSummarySaysTheLevel [

	presenter codeOrganizer: self packageOrganizer.
	self assert: (presenter summaryLabel label endsWith: '(level 2: the baseline and the code)')
]

{ #category : 'tests - doits' }
StBaselinerPresenterTest >> testTheTemplateOfADoItWithArgumentsNamesThem [

	self
		assert: (presenter methodTemplateFor: (BslRemoveLoadDoIt pre: #prepare:package: of: 'UI'))
		equals: 'prepare: loader package: packageSpec
	"Run by Metacello before loading ''UI''"

	' withCRs
]

{ #category : 'tests - doits' }
StBaselinerPresenterTest >> testTheTemplateOfAUnaryDoIt [

	self assert: (presenter methodTemplateFor: (BslRemoveLoadDoIt post: #registerTools of: 'UI')) equals: 'registerTools
	"Run by Metacello after loading ''UI''"

	' withCRs
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testTheTitleNamesTheBaseline [

	self assert: (presenter windowTitle includesSubstring: 'BaselineOfProbe')
]

{ #category : 'tests - editing' }
StBaselinerPresenterTest >> testTheTitleOnlyNamesTheBaselineAfterAChange [

	presenter applyTransformation: (BslAddPackage name: 'Model').
	self assert: presenter windowTitle equals: 'Baseliner: ' , presenter model baselineClassName
]

{ #category : 'tests - requirers' }
StBaselinerPresenterTest >> testTheTreeExplainsBoldAndItalic [

	self assert: (presenter elementTree help includesSubstring: 'Bold').
	self assert: (presenter elementTree help includesSubstring: 'Italic')
]

{ #category : 'tests - requirers' }
StBaselinerPresenterTest >> testTheTreeHelpSaysThroughWhatOthersDependOnTheSelection [

	self useGraphGenerators.
	self selectElement: 'PolyMath'.
	self assert: (presenter elementTree help includesSubstring: 'Generators-Tests depends on PolyMath through Generators')
]

{ #category : 'tests - requirers' }
StBaselinerPresenterTest >> testTheTreeHelpSaysWhoDependsDirectlyOnTheSelection [

	self useGraphGenerators.
	self selectElement: 'PolyMath'.
	self assert: (presenter elementTree help includesSubstring: 'Generators depends directly on PolyMath')
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testTheTreeShowsTheElementsOfTheProfile [

	self assert: self packageNames equals: #( 'Core' 'UI' ).
	self assert: ((presenter elementsIn: #projects) collect: [ :each | each name ] as: Array) equals: #( 'Clap' ).
	self assert: ((presenter elementsIn: #groups) collect: [ :each | each name ] as: Array) equals: #( 'default' )
]

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testTheUndoButtonIsEnabledWhenThereIsSomethingToUndo [

	self deny: presenter undoButton isEnabled.
	presenter applyTransformation: (BslAddPackage name: 'Model').
	self assert: presenter undoButton isEnabled.
	presenter undo.
	self deny: presenter undoButton isEnabled
]

{ #category : 'tests - dependents' }
StBaselinerPresenterTest >> testUncheckingDependentsRemovesTheChildren [

	self useLoadedClapDeclaring: 'spec baseline: ''Zork'' with: [ spec repository: ''github://o/zork:v2.0.0/src'' ]'.
	presenter dependentsCheckBox state: true.
	presenter dependentsCheckBox state: false.
	self assert: self clapChildren isEmpty
]

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testUndoTakesTheTransformationBack [

	presenter applyTransformation: (BslAddPackage name: 'Model').
	presenter undo.
	self assert: self packageNames equals: #( 'Core' 'UI' ).
	self assert: (self findingKinds includes: #undeclaredName)
]

{ #category : 'tests - editing' }
StBaselinerPresenterTest >> testUndoWritesThePreviousMethodBackToTheBaselineClass [

	| original |
	self useDocumentOnClass.
	original := (presenter model origin baselineClass >> #baseline:) sourceCode.
	presenter applyTransformation: (BslAddPackage name: 'Model').
	presenter undo.
	self assert: (presenter model origin baselineClass >> #baseline:) sourceCode equals: original.
	self deny: presenter undoButton isEnabled
]

{ #category : 'tests - findings' }
StBaselinerPresenterTest >> testUnusedPackagesOnDiskAreNotCheckedByDefault [

	self deny: presenter unusedOnDiskCheckBox state.
	self assert: (presenter checks noneSatisfy: [ :each | each isKindOf: BslUnusedPackageOnDiskCheck ]).
	self deny: presenter checks isEmpty
]

{ #category : 'tests - findings' }
StBaselinerPresenterTest >> testUnusedRequirementOfUnloadedPackageOffersNoBrowse [

	| finding |
	finding := BslFinding infoKind: #unusedRequirement subject: 'Not-A-Loaded-Package' text: 'unused'.
	self deny: ((presenter otherActionsFor: finding) anySatisfy: [ :each | each key beginsWith: 'Browse' ])
]

{ #category : 'tests - findings' }
StBaselinerPresenterTest >> testUnusedRequirementOffersToBrowseItsUser [

	| finding labels |
	finding := BslFinding infoKind: #unusedRequirement subject: 'NewTools-Baseliner-UI' text: 'unused'.
	labels := (presenter otherActionsFor: finding) collect: [ :each | each key ].
	self assert: (labels includes: 'Browse package ''NewTools-Baseliner-UI''')
]

{ #category : 'tests - findings' }
StBaselinerPresenterTest >> testUnusedRequirementOffersToBrowseTheDependantsOfTheRequiredPackage [

	| finding labels |
	finding := (BslFinding infoKind: #unusedRequirement subject: 'Not-A-Loaded-Package' text: 'unused')
		           addFix: (BslRemoveRequirement package: 'Not-A-Loaded-Package' requirement: 'NewTools-Baseliner-Core');
		           yourself.
	labels := (presenter otherActionsFor: finding) collect: [ :each | each key ].
	self assert: (labels includes: 'Browse dependants of ''NewTools-Baseliner-Core''')
]

{ #category : 'tests - findings' }
StBaselinerPresenterTest >> testUnusedRequirementOffersToIgnoreIt [

	| finding |
	finding := BslFinding infoKind: #unusedRequirement subject: 'NewTools-Baseliner-UI' text: 'unused'.
	self assert: ((presenter otherActionsFor: finding) anySatisfy: [ :each | each key = 'Ignore alert' ])
]

{ #category : 'tests - clones' }
StBaselinerPresenterTest >> testUpdatingTheCloneOfTheProjectOfAFindingFetchesIt [

	self useBaselineWithAnUnpinnedClap.
	presenter updateCloneOf: (presenter projectOfFinding: self unpinnedFinding).
	self assert: (presenter repositoryAccess fetches includes: 'github://o/clap')
]

{ #category : 'tests - all findings' }
StBaselinerPresenterTest >> testWithAllTheFindingsOfEveryElementAreShown [

	presenter selectElementNamed: 'Clap'.
	self assert: self findingKinds equals: #( #undeclaredName )
]

{ #category : 'tests - all findings' }
StBaselinerPresenterTest >> testWithoutAllOnlyTheFindingsOfTheSelectedElementAreShown [

	presenter selectElementNamed: 'Clap'.
	presenter allCheckBox state: false.
	self assert: presenter findingTable items isEmpty
]

{ #category : 'tests - all findings' }
StBaselinerPresenterTest >> testWithoutAllSelectingAnElementShowsItsFindings [

	presenter allCheckBox state: false.
	presenter selectElementNamed: 'UI'.
	self assert: self findingKinds equals: #( #undeclaredName )
]

{ #category : 'tests - all findings' }
StBaselinerPresenterTest >> testWithoutAllTheSummaryCountsTheFindingsShown [

	presenter selectElementNamed: 'Clap'.
	presenter allCheckBox state: false.
	self assert: (presenter summaryLabel label beginsWith: 'No finding')
]

{ #category : 'tests - dependents' }
StBaselinerPresenterTest >> testWithoutDependentsAProjectHasNoChildren [

	self useLoadedClapDeclaring: 'spec baseline: ''Zork'' with: [ spec repository: ''github://o/zork:v2.0.0/src'' ]'.
	self assert: self clapChildren isEmpty
]

{ #category : 'tests - dependents' }
StBaselinerPresenterTest >> testWithoutDependentsTheProjectsAreNotExpanded [

	self useLoadedClapDeclaring: 'spec baseline: ''Zork'' with: [ spec repository: ''github://o/zork:v2.0.0/src'' ]'.
	presenter open.
	[ self deny: (presenter elementTree isExpanded: (presenter elementPathOf: 'Clap')) ] ensure: [
		presenter withWindowDo: [ :window | window close ] ]
]

{ #category : 'tests - selection' }
StBaselinerPresenterTest >> testWithoutProjectTheFirstPackageIsSelected [

	presenter := StBaselinerPresenter
		             newApplication: SpApplication new
		             model: (self documentWithBaseline: 'spec package: ''Core''. spec package: ''UI''').
	self assert: presenter elementTree selectedItem name equals: 'Core'
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> unpinnedFinding [

	^ presenter findingTable items detect: [ :each | each kind = #unpinnedProject ]
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> useBaseline: aString [
	"Look at a baseline declaring aString instead of the default declarations"

	presenter := StBaselinerPresenter newApplication: SpApplication new model: (self documentWithBaseline: aString)
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> useBaselineWithAGemStoneFinding [
	"A baseline whose only finding, an undeclared requirement of Core-GemStone, concerns only the gemstone profile"

	presenter model: (self documentWithBaseline:
		 'spec package: ''Core''. spec for: #gemstone do: [ spec package: ''Core-GemStone'' with: [ spec requires: #( ''Zork'' ) ] ]')
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> useBaselineWithAnUnpinnedClap [
	"A baseline following the branch master of Clap, so with an #unpinnedProject finding on Clap, read through a record of the repositories that knows Clap"

	presenter repositoryAccess: (BslRecordedRepositoryAccess new
		 repository: 'github://o/clap' commits: #( 'First' );
		 yourself).
	presenter model: (self documentWithBaseline:
		 'spec baseline: ''Clap'' with: [ spec repository: ''github://o/clap:master/src'' ]. spec package: ''Core'' with: [ spec requires: #( ''Clap'' ) ]')
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> useDocumentOnClass [
	"Look at a document on a baseline class, which can be saved, instead of one given as text"

	presenter := StBaselinerPresenter newApplication: SpApplication new model: (self documentOnClassWithBaseline: self declarations)
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> useGraphGenerators [
	"A project, a package requiring it, two packages requiring that one, a package not needing the project, and groups loading them"

	presenter model:
		(self documentWithBaseline: 'spec baseline: ''PolyMath'' with: [ spec repository: ''github://o/polymath:v1.0.0'' ].
		spec package: ''Graph''.
		spec package: ''Generators'' with: [ spec requires: #( ''Graph'' ''PolyMath'' ) ].
		spec package: ''Generators-Tests'' with: [ spec requires: #( ''Generators'' ) ].
		spec package: ''Generators-Examples'' with: [ spec requires: #( ''Generators'' ) ].
		spec group: ''Core'' with: #( ''Graph'' ).
		spec group: ''GraphGenerators'' with: #( ''Generators'' ).
		spec group: ''full'' with: #( ''Core'' ''GraphGenerators'' ).
		spec group: ''default'' with: #( ''Core'' )')
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> useLoadedBaselineDeclaring: aString [
	"Show the baseline of Clap, loaded in a private environment, declaring aString"

	| environment |
	environment := self newBaselineEnvironment.
	self baseline: 'Clap' declaring: aString in: environment.
	presenter baselineEnvironment: environment.
	presenter model: (BslBaselineDocument onClass: (environment at: #BaselineOfClap))
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> useLoadedClapDeclaring: aString [
	"Read the dependencies from a private environment where Clap is loaded, its baseline declaring aString"

	| environment |
	environment := self newBaselineEnvironment.
	self baseline: 'Clap' declaring: aString in: environment.
	presenter baselineEnvironment: environment
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> useStylesOfTheBaseliner [
	"Give the application of the presenter the styles the Baseliner contributes to the Pharo application"

	presenter application addStyleSheet: StBaselinerStyleContributor new styleSheetContribution
]
