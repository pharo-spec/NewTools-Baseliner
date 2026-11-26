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
StBaselinerPresenterTest >> declarations [
	"A project, three packages (one for GemStone only), a group, and an undeclared requirement"

	^ 'spec baseline: ''Clap'' with: [ spec repository: ''github://o/clap:v1.0.0/src'' ].
		spec package: ''Core''.
		spec package: ''UI'' with: [ spec requires: #( ''Core'' ''Model'' ) ].
		spec group: ''default'' with: #( ''UI'' ).
		spec for: #gemstone do: [ spec package: ''Core-GemStone'' ]'
]

{ #category : 'helpers' }
StBaselinerPresenterTest >> findingKinds [

	^ presenter findingTable items collect: [ :each | each kind ] as: Array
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

{ #category : 'tests' }
StBaselinerPresenterTest >> testAProfileThatCannotBeReadShowsNoElement [

	presenter model: (self documentWithBaseline: 'spec package: ''X''. spec group: ''X'' with: #( ''A'' )').
	self assert: self packageNames isEmpty.
	self assert: (self findingKinds includes: #unreadableBaseline)
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testCheckingTheCodeValidatesAtLevel2 [
	"The packages of the fixture are not loaded: level 2 says so"

	self deny: (self findingKinds includes: #unloadedPackage).
	presenter codeCheckBox state: true.
	self assert: (self findingKinds includes: #unloadedPackage)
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
StBaselinerPresenterTest >> testTheProfilesAreThoseOfTheDocument [

	self assert: presenter profileList items asArray equals: presenter model profiles asArray.
	self assert: presenter profileList selectedItem equals: BslProfile current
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

{ #category : 'tests' }
StBaselinerPresenterTest >> testTheTitleNamesTheBaseline [

	self assert: (presenter windowTitle includesSubstring: 'BaselineOfProbe')
]

{ #category : 'tests' }
StBaselinerPresenterTest >> testTheTreeShowsTheElementsOfTheProfile [

	self assert: self packageNames equals: #( 'Core' 'UI' ).
	self assert: ((presenter elementsIn: #projects) collect: [ :each | each name ] as: Array) equals: #( 'Clap' ).
	self assert: ((presenter elementsIn: #groups) collect: [ :each | each name ] as: Array) equals: #( 'default' )
]
