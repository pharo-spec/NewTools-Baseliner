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
StBaselinerPresenterTest >> declarations [
	"A project, three packages (one for GemStone only), a group, and an undeclared requirement"

	^ 'spec baseline: ''Clap'' with: [ spec repository: ''github://o/clap:v1.0.0/src'' ].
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

{ #category : 'helpers' }
StBaselinerPresenterTest >> saveAndCancel [
	"Ask the presenter to save, and answer the preview it shows after cancelling it"

	| preview |
	preview := nil.
	SpWindowSimulateOpenModal
		value: [ :dialog |
			preview := dialog presenter.
			dialog close ]
		during: [ presenter saveDocument ].
	^ preview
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
	presenter := StBaselinerPresenter newApplication: SpApplication new model: (self documentWithBaseline: self declarations)
]

{ #category : 'tests - unsaved changes' }
StBaselinerPresenterTest >> testAChangedElementIsColored [

	self changeClap.
	self assert: (presenter colorOf: (self elementNamed: 'Clap')) equals: presenter changedColor.
	self deny: (presenter colorOf: (self elementNamed: 'Core')) equals: presenter changedColor
]

{ #category : 'tests - unsaved changes' }
StBaselinerPresenterTest >> testAChangedElementIsMarked [

	self changeClap.
	self assert: (presenter labelOf: (self elementNamed: 'Clap')) equals: 'Clap (v1.1.0) *'.
	self assert: (presenter labelOf: (self elementNamed: 'Core')) equals: 'Core'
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

{ #category : 'tests - release' }
StBaselinerPresenterTest >> testActivatingAProjectOpensItsReleaser [

	| releases |
	self recordClapClone.
	self selectElement: 'Clap'.
	presenter elementTree doActivateSelected.
	releases := presenter application windows select: [ :each | each presenter isKindOf: StBaselinerReleasePresenter ].
	[ self assert: releases size equals: 1 ] ensure: [ releases do: [ :each | each close ] ]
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

{ #category : 'tests - release' }
StBaselinerPresenterTest >> testCancellingTheSaveBeforeReleasingReleasesNothing [

	| release |
	self useDocumentOnFile.
	self changeClap.
	presenter repositoryAccess: BslRecordedRepositoryAccess new.
	release := nil.
	SpWindowSimulateOpenModal
		value: [ :dialog |
			(dialog presenter isKindOf: SpConfirmDialog) ifTrue: [ dialog beOk ].
			dialog close ]
		during: [ release := presenter openRelease ].
	self assert: release isNil.
	self assert: presenter model hasUnsavedChanges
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
	self assert: (self elementNamed: 'Clap') referencedSpec repositoryDescriptions asArray equals: #( 'github://o/clap:v1.3.0/src' )
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testCheckingTheCodeValidatesAtLevel2 [
	"The packages of the fixture are not loaded: level 2 says so"

	self deny: (self findingKinds includes: #unloadedPackage).
	presenter codeCheckBox state: true.
	self assert: (self findingKinds includes: #unloadedPackage)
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

{ #category : 'tests' }
StBaselinerPresenterTest >> testReleaseOpensTheReleaseWindowOnTheBaseline [

	| release |
	release := presenter openReleaseWith: BslRecordedRepositoryAccess new.
	[
		self assert: release model root name equals: 'Probe'.
		self
			assert: release model root stateText
			equals:
			'not ready: no Iceberg repository of this image holds BaselineOfProbe: a release needs the clone of its repository to fetch, commit, tag and push. Clone its repository in Iceberg, or add the clone you have.' ]
		ensure: [ release withWindowDo: [ :window | window close ] ]
]

{ #category : 'tests - release' }
StBaselinerPresenterTest >> testReleasingUnsavedChangesAsksWhetherToSaveThem [

	| asked |
	self useDocumentOnFile.
	self changeClap.
	presenter repositoryAccess: BslRecordedRepositoryAccess new.
	asked := false.
	SpWindowSimulateOpenModal
		value: [ :dialog |
			asked := asked or: [ dialog presenter isKindOf: SpConfirmDialog ].
			dialog close ]
		during: [ presenter openRelease window close ].
	self assert: asked
]

{ #category : 'tests - release' }
StBaselinerPresenterTest >> testReleasingWithoutSavingReleasesTheBaselineAsSaved [

	| release |
	self useDocumentOnFile.
	self changeClap.
	release := self releaseAnswering: false.
	self assert: presenter model hasUnsavedChanges.
	self
		assert: (release model document sourceOf: presenter model baselineSelector)
		equals: (presenter model savedDocument sourceOf: presenter model baselineSelector)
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

{ #category : 'tests - saving' }
StBaselinerPresenterTest >> testSavingABaselineWithErrorsWarnsAboutThem [

	self useDocumentOnFile.
	presenter applyTransformation: (BslAddPackage name: 'Extra').
	self assert: (self saveAndCancel descriptionLabel label includesSubstring: '1 error')
]

{ #category : 'tests - saving' }
StBaselinerPresenterTest >> testSavingABaselineWithoutErrorsDoesNotWarn [

	self useDocumentOnFile.
	presenter applyTransformation: (BslAddPackage name: 'Model').
	self deny: (self saveAndCancel descriptionLabel label includesSubstring: 'error')
]

{ #category : 'tests - release' }
StBaselinerPresenterTest >> testSavingBeforeReleasingSavesTheChanges [

	| release |
	self useDocumentOnFile.
	self changeClap.
	release := self releaseAnswering: true.
	self deny: presenter model hasUnsavedChanges.
	self assert: release model document identicalTo: presenter model
]

{ #category : 'tests - saving' }
StBaselinerPresenterTest >> testSavingChangesNothingWhenCancelled [

	self useDocumentOnFile.
	presenter applyTransformation: (BslAddPackage name: 'Model').
	SpWindowSimulateOpenModal value: [ :dialog | dialog close ] during: [ presenter saveDocument ].
	self assert: presenter model hasUnsavedChanges.
	self assert: presenter undoButton isEnabled
]

{ #category : 'tests - unsaved changes' }
StBaselinerPresenterTest >> testSavingRemovesTheMarks [

	self useDocumentOnFile.
	self changeClap.
	SpWindowSimulateOpenModal
		value: [ :dialog |
			dialog beOk.
			dialog close ]
		during: [ presenter saveDocument ].
	self assert: (presenter labelOf: (self elementNamed: 'Clap')) equals: 'Clap (v1.1.0)'.
	self deny: (presenter windowTitle endsWith: '*')
]

{ #category : 'tests - saving' }
StBaselinerPresenterTest >> testSavingShowsTheChangesToSave [

	| preview |
	self useDocumentOnFile.
	presenter applyTransformation: (BslAddPackage name: 'Model').
	preview := self saveAndCancel.
	self assert: preview diff rightText equals: (presenter model sourceOf: #baseline:).
	self assert: (preview descriptionLabel label includesSubstring: presenter model origin description)
]

{ #category : 'tests - saving' }
StBaselinerPresenterTest >> testSavingWritesTheChangesWhenAccepted [

	self useDocumentOnFile.
	presenter applyTransformation: (BslAddPackage name: 'Model').
	SpWindowSimulateOpenModal value: [ :dialog | dialog beOk ] during: [ presenter saveDocument ].
	self deny: presenter model hasUnsavedChanges.
	self assert: (presenter model origin file contents includesSubstring: 'spec package: ''Model''').
	self deny: presenter saveButton isEnabled.
	self deny: presenter undoButton isEnabled
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testSelectingAFindingShowsItsLocation [

	| finding |
	finding := presenter findingTable items detect: [ :each | each kind = #undeclaredName ].
	presenter findingTable selectItem: finding.
	self assert: presenter sourceCode selectionInterval equals: finding location interval
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testSelectingAPackageShowsItsDetails [

	self selectElement: 'UI'.
	self assert: (presenter detailsText text asString includesSubstring: 'requires: Core, Model')
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testSelectingAProfileShowsItsElements [

	presenter profileList selectItem: (self profileNamed: 'gemstone').
	self assert: self packageNames equals: #( 'Core' 'UI' 'Core-GemStone' )
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testSelectingAProjectShowsItsRepository [

	self selectElement: 'Clap'.
	self assert: (presenter detailsText text asString includesSubstring: 'github://o/clap:v1.0.0/src')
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

	self assert: ((presenter actionsFor: #packages) collect: [ :each | each key ] as: Array) equals: #( 'Add a package...' )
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
		equals: #( 'Set the repository...' 'Change the tag...' 'Set what it loads...' 'Remove the project' )
]

{ #category : 'tests - selection' }
StBaselinerPresenterTest >> testTheDefaultIsSelectedWhenTheSelectedElementGoesAway [

	self selectElement: 'UI'.
	presenter applyTransformation: (BslRemovePackage name: 'UI').
	self assert: presenter elementTree selectedItem name equals: 'Clap'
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

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testTheMenuOfAFindingOffersItsFixes [

	| finding |
	finding := presenter findingTable items detect: [ :each | each kind = #undeclaredName ].
	self
		assert: ((presenter findingMenuFor: finding) menuGroups first menuItems collect: [ :each | each name ] as: Array)
		equals: #( 'Add the package ''Model''' 'Remove the requirement of ''UI'' on ''Model''' )
]

{ #category : 'tests - release' }
StBaselinerPresenterTest >> testTheMenuOfAPackageDoesNotOpenAReleaser [

	self selectElement: 'Core'.
	self deny:
		((presenter elementMenu menuGroups flatCollect: [ :each | each menuItems ]) anySatisfy: [ :each | each name = 'Open Releaser' ])
]

{ #category : 'tests - release' }
StBaselinerPresenterTest >> testTheMenuOfAProjectOpensItsReleaser [

	self selectElement: 'Clap'.
	self
		assert: (presenter elementMenu menuGroups last menuItems collect: [ :each | each name ] as: Array)
		equals: #( 'Open Releaser' )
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

{ #category : 'tests - unsaved changes' }
StBaselinerPresenterTest >> testTheSaveButtonComesJustAfterTheCheckBox [

	| row |
	row := presenter layout children first.
	self assert: (row children after: presenter codeCheckBox) identicalTo: presenter editToolbar.
	self assert: presenter editToolbar leftItems first identicalTo: presenter saveButton
]

{ #category : 'tests - saving' }
StBaselinerPresenterTest >> testTheSaveButtonIsDisabledForADocumentGivenAsText [

	presenter applyTransformation: (BslAddPackage name: 'Model').
	self deny: presenter saveButton isEnabled
]

{ #category : 'tests - saving' }
StBaselinerPresenterTest >> testTheSaveButtonIsEnabledWhenThereAreUnsavedChanges [

	self useDocumentOnFile.
	self deny: presenter saveButton isEnabled.
	presenter applyTransformation: (BslAddPackage name: 'Model').
	self assert: presenter saveButton isEnabled.
	presenter undo.
	self deny: presenter saveButton isEnabled
]

{ #category : 'tests - selection' }
StBaselinerPresenterTest >> testTheSelectedElementIsShown [

	self assert: (presenter detailsText text asString includesSubstring: 'Clap').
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
StBaselinerPresenterTest >> testTheSummaryOfACleanBaseline [

	presenter model: (BslBaselineDocument onTonelString: self fixtureTonel).
	self assert: presenter summaryLabel label equals: 'No finding (level 1)'
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testTheSummarySaysTheLevel [

	presenter codeCheckBox state: true.
	self assert: (presenter summaryLabel label endsWith: '(level 2: the baseline and the code)')
]

{ #category : 'tests - unsaved changes' }
StBaselinerPresenterTest >> testTheTitleMarksUnsavedChanges [

	self changeClap.
	self assert: (presenter windowTitle endsWith: ' *')
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testTheTitleNamesTheBaseline [

	self assert: (presenter windowTitle includesSubstring: 'BaselineOfProbe')
]

{ #category : 'tests - unsaved changes' }
StBaselinerPresenterTest >> testTheTitleOfTheOpenWindowMarksUnsavedChanges [

	| window |
	window := presenter open.
	[
		self changeClap.
		self assert: window title equals: presenter windowTitle ] ensure: [ window close ]
]

{ #category : 'tests - unsaved changes' }
StBaselinerPresenterTest >> testTheTreeShowsTheColorsOfTheElements [

	self changeClap.
	self assert: (presenter elementTree displayColor value: (self elementNamed: 'Clap')) equals: presenter changedColor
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

{ #category : 'tests - transformations' }
StBaselinerPresenterTest >> testUndoTakesTheTransformationBack [

	presenter applyTransformation: (BslAddPackage name: 'Model').
	presenter undo.
	self assert: self packageNames equals: #( 'Core' 'UI' ).
	self assert: (self findingKinds includes: #undeclaredName)
]

{ #category : 'tests - unsaved changes' }
StBaselinerPresenterTest >> testWithoutChangeNothingIsMarked [

	self deny: (presenter windowTitle endsWith: '*').
	self assert: (presenter labelOf: (self elementNamed: 'Clap')) equals: 'Clap (v1.0.0)'
]

{ #category : 'tests - selection' }
StBaselinerPresenterTest >> testWithoutProjectTheFirstPackageIsSelected [

	presenter := StBaselinerPresenter
		             newApplication: SpApplication new
		             model: (self documentWithBaseline: 'spec package: ''Core''. spec package: ''UI''').
	self assert: presenter elementTree selectedItem name equals: 'Core'
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> useBaseline: aString [
	"Look at a baseline declaring aString instead of the default declarations"

	presenter := StBaselinerPresenter newApplication: SpApplication new model: (self documentWithBaseline: aString)
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> useDocumentOnFile [
	"Look at a document on a Tonel file, which can be saved, instead of one given as text"

	presenter := StBaselinerPresenter newApplication: SpApplication new model: (self documentOnFileWithBaseline: self declarations)
]
