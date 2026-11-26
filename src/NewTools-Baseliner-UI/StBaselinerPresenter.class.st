"
I am the Baseliner: a window to read and check a Metacello baseline (a `BaselineOf` class of the image, or its Tonel file on disk).

My model is a `BslBaselineDocument`. I show, for the profile chosen in the drop list (a platform the baseline mentions), its projects, packages and groups in a tree; the details and the declaration of the selected one; and, at the bottom, the findings of `BslValidator` under all the profiles, errors first, with a summary line counting them. Selecting a finding selects its code in the source. ""Check the code"" also runs the level 2 checks, which compare the baseline with the code of its packages loaded in the image.

## Examples

```
StBaselinerPresenter exampleWithProblems.
StBaselinerPresenter exampleBaseliner
```

## Design Rationale

- I only read and validate for now: the editing actions and the fixes of the findings come with the transformations (step 4 of the plan), and saving after them.
- The tree is computed from the version spec of the selected profile, so an element declared only for another platform is shown only under that profile. When Metacello cannot read the baseline under a profile, the tree is empty and the findings say why.
- The findings come from all the profiles at once (their Profiles column says which), independently of the profile shown in the tree.
- Level 2 is off by default: it reads the packages of the image, and only makes sense when the project is loaded.

## Usage

1. `StBaselinerPresenter class>>openOn:` (a document) and `StBaselinerPresenter class>>openOnClass:` (a `BaselineOf` class) open me in the Pharo application. The ""Open..."" button replaces my document by one read from a Tonel file.
2. Each new document (`model:`) refills the profiles and validates it again; ""Validate"" and ""Check the code"" validate again the current one.
3. `report` answers the `BslValidationReport` of the last validation.

## Implementation Notes

- The categories of the tree (`#projects`, `#packages`, `#groups`) are its roots; their children are the specs of the version (`elementsIn:`), so the tree holds Metacello specs and symbols.
- The declaration of an element is found by name in the document (`declarationsNamed:in:`), not in the spec: specs do not know where they were declared.
"
Class {
	#name : 'StBaselinerPresenter',
	#superclass : 'SpPresenterWithModel',
	#instVars : [
		'toolbar',
		'profileList',
		'codeCheckBox',
		'elementTree',
		'detailsText',
		'sourceCode',
		'findingTable',
		'report',
		'version',
		'summaryLabel'
	],
	#category : 'NewTools-Baseliner-UI',
	#package : 'NewTools-Baseliner-UI'
}

{ #category : 'examples' }
StBaselinerPresenter class >> exampleBaseliner [
	"A Baseliner on the baseline of the Baseliner itself, which has no problem"

	<example>
	self openOnClass: BaselineOfNewToolsBaseliner
]

{ #category : 'examples' }
StBaselinerPresenter class >> exampleWithProblems [
	"A Baseliner on a small baseline with one problem of most kinds the validator finds"

	<example>
	self openOn: BslBaselineDocument instanceWithProblems
]

{ #category : 'instances' }
StBaselinerPresenter class >> instanceWithProblems [

	<sampleInstance>
	^ self newApplication: SpApplication new model: BslBaselineDocument instanceWithProblems
]

{ #category : 'instance creation' }
StBaselinerPresenter class >> openOn: aDocument [
	"Open a Baseliner on aDocument, a BslBaselineDocument, in the Pharo application"

	^ (self newApplication: StPharoApplication current model: aDocument) open
]

{ #category : 'instance creation' }
StBaselinerPresenter class >> openOnClass: aBaselineClass [
	"Open a Baseliner on the BaselineOf class aBaselineClass of the image"

	^ self openOn: (BslBaselineDocument onClass: aBaselineClass)
]

{ #category : 'private - tree' }
StBaselinerPresenter >> categories [

	^ #( #projects #packages #groups )
]

{ #category : 'private - tree' }
StBaselinerPresenter >> childrenOf: anItem [

	^ anItem isString
		  ifTrue: [ self elementsIn: anItem ]
		  ifFalse: [ #(  ) ]
]

{ #category : 'accessing - presenters' }
StBaselinerPresenter >> codeCheckBox [

	^ codeCheckBox
]

{ #category : 'initialization' }
StBaselinerPresenter >> connectPresenters [

	profileList whenSelectedItemChangedDo: [ :each | self showProfile: each ].
	codeCheckBox whenChangedDo: [ self validateBaseline ].
	elementTree whenSelectedItemChangedDo: [ :each | self showElement: each ].
	findingTable whenSelectedItemChangedDo: [ :each | each ifNotNil: [ self showFinding: each ] ]
]

{ #category : 'private - findings' }
StBaselinerPresenter >> count: anInteger of: aNoun [
	"anInteger followed by aNoun, in the plural unless anInteger is 1"

	^ '{1} {2}' format: {
		  anInteger.
		  (anInteger = 1
			   ifTrue: [ aNoun ]
			   ifFalse: [ aNoun , 's' ]) }
]

{ #category : 'layout' }
StBaselinerPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  add: (SpBoxLayout newLeftToRight
			   spacing: 10;
			   add: toolbar expand: false;
			   add: profileList withConstraints: [ :constraints | constraints width: 160 ];
			   add: codeCheckBox expand: false;
			   yourself)
		  expand: false;
		  add: (SpPanedLayout newTopToBottom
			   positionOfSlider: 65 percent;
			   add: (SpPanedLayout newLeftToRight
				    positionOfSlider: 30 percent;
				    add: elementTree;
				    add: (SpPanedLayout newTopToBottom
					     positionOfSlider: 30 percent;
					     add: detailsText;
					     add: sourceCode;
					     yourself);
				    yourself);
			   add: (SpBoxLayout newTopToBottom
				    add: summaryLabel expand: false;
				    add: findingTable;
				    yourself);
			   yourself);
		  yourself
]

{ #category : 'private - details' }
StBaselinerPresenter >> describe: aSpec [
	"What the baseline says of aSpec under the profile shown, and where"

	^ String streamContents: [ :stream |
		  stream
			  nextPutAll: (self kindOf: aSpec);
			  space;
			  nextPutAll: aSpec name;
			  cr.
		  (self propertiesOf: aSpec) do: [ :each |
			  stream
				  nextPutAll: each key;
				  nextPutAll: ': ';
				  nextPutAll: each value;
				  cr ].
		  (self model declarationsNamed: aSpec name in: self profile) do: [ :each |
			  stream
				  nextPutAll: 'declared in: ';
				  nextPutAll: each selector;
				  nextPutAll: ' (for: ';
				  nextPutAll: (' > ' join: (each attributeLevels collect: [ :level | ' ' join: level ]));
				  nextPutAll: ')';
				  cr ] ]
]

{ #category : 'accessing - presenters' }
StBaselinerPresenter >> detailsText [

	^ detailsText
]

{ #category : 'private - tree' }
StBaselinerPresenter >> elementPathOf: aName [
	"The path in the tree of the element named aName: the index of its category, then its index there"

	self categories doWithIndex: [ :category :index |
		(self elementsIn: category) doWithIndex: [ :each :elementIndex |
			each name = aName ifTrue: [
				^ {
					  index.
					  elementIndex } ] ] ].
	^ #(  )
]

{ #category : 'accessing - presenters' }
StBaselinerPresenter >> elementTree [

	^ elementTree
]

{ #category : 'private - tree' }
StBaselinerPresenter >> elementsIn: aCategory [
	"The specs of aCategory (#projects, #packages or #groups) under the profile shown, in the order of the baseline"

	| test |
	version ifNil: [ ^ #(  ) ].
	test := {
		        (#projects -> [ :spec | spec isProjectReferenceSpec ]).
		        (#packages -> [ :spec | spec isPackageSpec ]).
		        (#groups -> [ :spec | spec isGroupSpec ]) } asDictionary at: aCategory.
	^ (version packagesSpec loadableSpecs select: test) asArray
]

{ #category : 'accessing - presenters' }
StBaselinerPresenter >> findingTable [

	^ findingTable
]

{ #category : 'private - tree' }
StBaselinerPresenter >> iconOf: anItem [

	anItem isString ifTrue: [ ^ self iconNamed: #group ].
	anItem isProjectReferenceSpec ifTrue: [ ^ self iconNamed: #configuration ].
	anItem isPackageSpec ifTrue: [ ^ self iconNamed: #package ].
	^ self iconNamed: #references
]

{ #category : 'private - findings' }
StBaselinerPresenter >> iconOfFinding: aFinding [

	aFinding isError ifTrue: [ ^ self iconNamed: #smallError ].
	aFinding isWarning ifTrue: [ ^ self iconNamed: #smallWarning ].
	^ self iconNamed: #smallInfo
]

{ #category : 'initialization' }
StBaselinerPresenter >> initializePresenters [

	toolbar := self newToolbar
		           add: (self newToolbarButton
			            label: 'Open...';
			            icon: (self iconNamed: #open);
			            help: 'Open the Tonel file of a baseline (BaselineOfFoo.class.st)';
			            action: [ self openFile ];
			            yourself);
		           add: (self newToolbarButton
			            label: 'Validate';
			            icon: (self iconNamed: #smallOk);
			            help: 'Check the baseline again under all its profiles';
			            action: [ self validateBaseline ];
			            yourself);
		           yourself.
	profileList := self newDropList
		               display: [ :each | each name ];
		               help: 'The platform whose packages, groups and projects the tree shows';
		               yourself.
	codeCheckBox := self newCheckBox
		                label: 'Check the code';
		                help: 'Also compare the baseline with the code of its packages loaded in this image';
		                yourself.
	elementTree := self newEasyTreeListView
		               display: [ :each | self labelOf: each ];
		               displayIcon: [ :each | self iconOf: each ];
		               children: [ :each | self childrenOf: each ];
		               yourself.
	detailsText := self newText
		               beNotEditable;
		               yourself.
	sourceCode := self newCode
		              beNotEditable;
		              yourself.
	summaryLabel := self newLabel.
	findingTable := self newFindingTable
]

{ #category : 'initialization' }
StBaselinerPresenter >> initializeWindow: aWindowPresenter [

	super initializeWindow: aWindowPresenter.
	aWindowPresenter
		title: self windowTitle;
		initialExtent: 1000 @ 700
]

{ #category : 'private - details' }
StBaselinerPresenter >> kindOf: aSpec [

	aSpec isProjectReferenceSpec ifTrue: [ ^ 'Project' ].
	aSpec isPackageSpec ifTrue: [ ^ 'Package' ].
	^ 'Group'
]

{ #category : 'private - tree' }
StBaselinerPresenter >> labelOf: anItem [

	^ anItem isString
		  ifTrue: [ anItem capitalized ]
		  ifFalse: [ anItem name ]
]

{ #category : 'initialization' }
StBaselinerPresenter >> modelChanged [
	"Show the profiles of the new document, the current Pharo first selected, and validate it"

	profileList items: self model profiles.
	profileList selectItem: ((self model profiles includes: BslProfile current)
		 ifTrue: [ BslProfile current ]
		 ifFalse: [ self model profiles first ]).
	self validateBaseline.
	self withWindowDo: [ :window | window title: self windowTitle ]
]

{ #category : 'initialization' }
StBaselinerPresenter >> newFindingTable [
	"The findings, one per row: severity, kind, subject, profiles, and the text, which gets the remaining width"

	^ self newEasyColumnView
		  addColumn: (SpImageTableColumn new
			   width: 24;
			   evaluated: [ :each | self iconOfFinding: each ];
			   yourself);
		  addColumn: ((SpStringTableColumn title: 'Kind' evaluated: [ :each | each kind ])
			   width: 160;
			   yourself);
		  addColumn: ((SpStringTableColumn title: 'Subject' evaluated: [ :each | each subject ])
			   width: 160;
			   yourself);
		  addColumn: ((SpStringTableColumn
			    title: 'Profiles'
			    evaluated: [ :each | ', ' join: (each profiles collect: [ :profileOfFinding | profileOfFinding name ]) ])
				   width: 120;
				   yourself);
		  addColumn: (SpStringTableColumn title: 'Finding' evaluated: [ :each | each text ]);
		  yourself
]

{ #category : 'actions' }
StBaselinerPresenter >> openFile [
	"Ask for the Tonel file of a baseline and show it"

	| selection |
	selection := StOpenFilePresenter new
		             title: 'Open the Tonel file of a baseline';
		             extensions: #( 'st' ) named: 'Tonel files';
		             openModal.
	selection ifNil: [ ^ self ].
	self openFileReference: (selection isCollection
		 ifTrue: [ selection first ]
		 ifFalse: [ selection ])
]

{ #category : 'actions' }
StBaselinerPresenter >> openFileReference: aFileReference [

	[ self model: (BslBaselineDocument onTonelFile: aFileReference) ]
		on: BslInvalidBaseline
		do: [ :error | self inform: error messageText ]
]

{ #category : 'accessing' }
StBaselinerPresenter >> profile [
	"The profile whose elements the tree shows"

	^ profileList selectedItem
]

{ #category : 'accessing - presenters' }
StBaselinerPresenter >> profileList [

	^ profileList
]

{ #category : 'private - details' }
StBaselinerPresenter >> propertiesOf: aSpec [
	"Labels and values of what is declared for aSpec, without the empty ones"

	| declared |
	declared := aSpec isProjectReferenceSpec
		            ifTrue: [
			            (aSpec referencedSpec repositoryDescriptions collect: [ :each | 'repository' -> each ] as: Array)
			            , { ('loads' -> (', ' join: (aSpec referencedSpec loads ifNil: [ #(  ) ]))) } ]
		            ifFalse: [
			            aSpec isPackageSpec
				            ifTrue: [ { ('requires' -> (', ' join: aSpec requires)) } ]
				            ifFalse: [ { ('includes' -> (', ' join: aSpec includes)) } ] ].
	^ declared reject: [ :each | each value isEmpty ]
]

{ #category : 'private - findings' }
StBaselinerPresenter >> rankOf: aFinding [

	aFinding isError ifTrue: [ ^ 1 ].
	aFinding isWarning ifTrue: [ ^ 2 ].
	^ 3
]

{ #category : 'accessing' }
StBaselinerPresenter >> report [
	"The report of the last validation"

	^ report
]

{ #category : 'private - showing' }
StBaselinerPresenter >> showElement: anItem [
	"Show the details of anItem, a spec, and its declaration"

	(anItem isNil or: [ anItem isString ]) ifTrue: [ ^ detailsText text: '' ].
	detailsText text: (self describe: anItem).
	(self model declarationsNamed: anItem name in: self profile) ifNotEmpty: [ :declarations |
		self showLocation: declarations first location ]
]

{ #category : 'private - showing' }
StBaselinerPresenter >> showFinding: aFinding [

	aFinding location ifNotNil: [ :location | self showLocation: location ]
]

{ #category : 'private - showing' }
StBaselinerPresenter >> showLocation: aSourceLocation [
	"Show the method of aSourceLocation, the code it covers selected"

	sourceCode text: (self model sourceOf: aSourceLocation selector).
	sourceCode selectionInterval: aSourceLocation interval
]

{ #category : 'private - showing' }
StBaselinerPresenter >> showProfile: aProfile [
	"Show the packages, groups and projects of the baseline under aProfile; none when Metacello cannot read it there (the findings say why)"

	version := aProfile ifNotNil: [
		           [ self model versionFor: aProfile ]
			           on: Error
			           do: [ nil ] ].
	elementTree roots: self categories.
	elementTree expandRoots
]

{ #category : 'accessing - presenters' }
StBaselinerPresenter >> sourceCode [

	^ sourceCode
]

{ #category : 'private - findings' }
StBaselinerPresenter >> summaryAtLevel: aLevel [
	"One line counting the findings of the last report by severity, and saying what was checked"

	| levelText |
	levelText := aLevel = 1
		             ifTrue: [ '(level 1)' ]
		             ifFalse: [ '(level 2: the baseline and the code)' ].
	report isEmpty ifTrue: [ ^ 'No finding {1}' format: { levelText } ].
	^ '{1}, {2}, {3} {4}' format: {
		  (self count: report errors size of: 'error').
		  (self count: report warnings size of: 'warning').
		  (self count: report infos size of: 'info').
		  levelText }
]

{ #category : 'accessing - presenters' }
StBaselinerPresenter >> summaryLabel [

	^ summaryLabel
]

{ #category : 'actions' }
StBaselinerPresenter >> validateBaseline [
	"Validate the baseline under all its profiles, also against the code when asked, and show the findings, errors first"

	| validator |
	validator := (BslValidator on: self model) packageOrganizer: (codeCheckBox state ifTrue: [ self packageOrganizer ]).
	report := validator validate.
	findingTable items: (report findings sorted: [ :a :b | (self rankOf: a) <= (self rankOf: b) ]).
	summaryLabel label: (self summaryAtLevel: validator level)
]

{ #category : 'accessing' }
StBaselinerPresenter >> windowTitle [

	^ 'Baseliner: ' , self model baselineClassName
]
