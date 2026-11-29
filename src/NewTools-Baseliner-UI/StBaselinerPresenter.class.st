"
I am the Baseliner: a window to read, check and change a Metacello baseline (a `BaselineOf` class of the image, or its Tonel file on disk).

My model is a `BslBaselineDocument`. I show, for the profile chosen in the drop list (a platform the baseline mentions), its projects, packages and groups in a tree; the details and the declaration of the selected one; and, at the bottom, the findings of `BslValidator` under all the profiles, errors first, with a summary line counting them. Selecting a finding selects its code in the source. ""Vs Image"", next to ""Validate"", also runs the level 2 checks, which compare the baseline with the code of its packages loaded in the image. ""Release..."" opens the release window of the baseline (`StBaselinerReleasePresenter`).

## Examples

```
StBaselinerPresenter exampleWithProblems.
StBaselinerPresenter exampleBaseliner
```

## Design Rationale

- I change the baseline only through transformations (`BslTransformation`): the fixes of a finding (its context menu) and the actions on an element of the tree (its context menu, asking what they need). Each one is previewed (`StBaselinerChangesPresenter`) before it is applied, and ""Undo"" takes it back. ""Save"" shows the diff of every method changed since the document was read or saved, and writes them back to the class or the file it came from; a baseline with errors is saved only after a warning (""Save anyway""). Once saved, the changes can no longer be undone. Until then, the tree marks the elements changed with * and a color, and the title the baseline with *: the changes stay in the window until saved. A release reads the baseline as saved, so ""Release..."" asks first whether to save them.
- The tree is computed from the version spec of the selected profile, so an element declared only for another platform is shown only under that profile. When Metacello cannot read the baseline under a profile, the tree is empty and the findings say why.
- The findings come from all the profiles at once (their Profiles column says which), independently of the profile shown in the tree.
- Level 2 is off by default: it reads the packages of the image, and only makes sense when the project is loaded.

## Usage

1. `StBaselinerPresenter class>>openOn:` (a document) and `StBaselinerPresenter class>>openOnClass:` (a `BaselineOf` class) open me in the Pharo application. The ""Open..."" button replaces my document by one on a `BaselineOf` class chosen in a `StBrowserSearchPresenter`; ""From file..."" by one read from a Tonel file, for the rare baseline that is not in the image.
2. Each new document (`model:`) refills the profiles and validates it again, and its first project is selected (its first package when it has none); after an edit or a change of profile, the selected element stays selected while it is still there; ""Validate"" and ""Vs Image"" validate again the current one.
3. `previewAndApply:` shows a transformation and applies it when accepted; `applyTransformation:` applies it at once; both show the changed method, the new tree and the new findings. `undo` takes back the last one.
4. `saveDocument` shows the unsaved changes and saves them when accepted; the Save button is enabled when there are some and the document has an origin to save to.
5. `report` answers the `BslValidationReport` of the last validation.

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
		'summaryLabel',
		'undoButton',
		'saveButton',
		'editToolbar',
		'repositoryAccess',
		'changedNames'
	],
	#category : 'NewTools-Baseliner-UI',
	#package : 'NewTools-Baseliner-UI'
}

{ #category : 'dialogs' }
StBaselinerPresenter class >> chooseBaselineClassFrom: aPresenter [
	"Ask, in a dialog opened by aPresenter, for a BaselineOf class of the image. Answer it, or nil when cancelled"

	^ [
		  (aPresenter instantiate: StBrowserSearchPresenter) searchConfiguring: [ :search :dialog |
			  dialog title: 'Open a baseline of the image'.
			  search items: (BaselineOf allSubclasses sorted: #name ascending) ] ]
		  on: CmCommandAborted
		  do: [ :exception | exception return: nil ]
]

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

{ #category : 'private - menus' }
StBaselinerPresenter >> actionsFor: anItem [
	"Associations from a label to a block answering the transformation to apply on anItem, or nil when the user cancels"

	anItem isSymbol ifTrue: [ ^ self actionsForCategory: anItem ].
	anItem isProjectReferenceSpec ifTrue: [ ^ self actionsForProject: anItem ].
	anItem isPackageSpec ifTrue: [ ^ self actionsForPackage: anItem ].
	^ self actionsForGroup: anItem
]

{ #category : 'private - menus' }
StBaselinerPresenter >> actionsForCategory: aCategory [

	aCategory = #packages ifTrue: [
		^ { ('Add a package...' -> [ (self request: 'Name of the new package') ifNotNil: [ :name | BslAddPackage name: name ] ]) } ].
	aCategory = #groups ifTrue: [
		^ { ('Add a group...' -> [ (self request: 'Name of the new group') ifNotNil: [ :name | BslAddGroup name: name members: #(  ) ] ]) } ].
	^ { ('Add a project...' -> [
		   (self request: 'Name of the project (its baseline is BaselineOf<name>)') ifNotNil: [ :name |
			   (self request: 'Repository of the project, with a version, e.g. github://owner/repository:v1.0.0/src') ifNotNil: [
				   :repository | BslAddProject name: name repository: repository ] ] ]) }
]

{ #category : 'private - menus' }
StBaselinerPresenter >> actionsForGroup: aSpec [

	| name |
	name := aSpec name.
	^ { ('Add a member...' -> [
		   (self request: 'Name of the package, group or project to include') ifNotNil: [ :member |
			   BslAddGroupMember group: name member: member ] ]) } , (aSpec includes collect: [ :each |
		   ('Remove the member {1}' format: { each printString }) -> [ BslRemoveGroupMember group: name member: each ] ])
	  , { ('Remove the group' -> [ BslRemoveGroup name: name ]) }
]

{ #category : 'private - menus' }
StBaselinerPresenter >> actionsForPackage: aSpec [

	| name |
	name := aSpec name.
	^ {
		  ('Rename...'
		   -> [
		   (self request: 'New name of the package' initialAnswer: name) ifNotNil: [ :newName | BslRenamePackage from: name to: newName ] ]).
		  ('Add a requirement...' -> [
			   (self request: 'Name of the package, group or project to require') ifNotNil: [ :required |
				   BslAddRequirement package: name requirement: required ] ]) } , (aSpec requires collect: [ :each |
		   ('Remove the requirement on {1}' format: { each printString }) -> [ BslRemoveRequirement package: name requirement: each ] ])
	  , { ('Remove the package' -> [ BslRemovePackage name: name ]) }
]

{ #category : 'private - menus' }
StBaselinerPresenter >> actionsForProject: aSpec [

	| name |
	name := aSpec name.
	^ {
		  ('Set the repository...' -> [
			   (self
				    request: 'Repository of the project, with a version'
				    initialAnswer:
				    (aSpec referencedSpec repositoryDescriptions ifEmpty: [ '' ] ifNotEmpty: [ :descriptions | descriptions first ]))
				   ifNotNil: [ :repository | BslSetProjectRepository project: name repository: repository ] ]).
		  ('Change the tag...' -> [ self changeTagTransformationFor: aSpec ]).
		  ('Set what it loads...' -> [
			   (self
				    request: 'Packages or groups to load, separated by spaces; none for its default group'
				    initialAnswer: (' ' join: (aSpec referencedSpec loads ifNil: [ #(  ) ]))) ifNotNil: [ :text |
				   BslSetProjectLoads project: name loads: (text substrings: ' ') ] ]).
		  ('Remove the project' -> [ BslRemoveProject name: name ]) }
]

{ #category : 'actions' }
StBaselinerPresenter >> applyTransformation: aTransformation [
	"Change the baseline with aTransformation, then show the changed method, the new tree and the new findings"

	| changes |
	changes := aTransformation changesIn: self model.
	self model apply: aTransformation.
	self documentChanged.
	changes ifNotEmpty: [ sourceCode text: (self model sourceOf: changes first selector) ]
]

{ #category : 'private - tree' }
StBaselinerPresenter >> categories [

	^ #( #projects #packages #groups )
]

{ #category : 'private - menus' }
StBaselinerPresenter >> changeTagTransformationFor: aSpec [
	"The transformation pinning the project aSpec to a tag chosen among the most recent of its repository, or nil when the user cancels or its repository has no tags to offer"

	| description tags |
	description := self repositoryDescriptionOf: aSpec.
	description ifNil: [
		self inform: aSpec name , ' has no repository of the form type://owner/project'.
		^ nil ].
	tags := [ self repositoryAccess recentTagNamesOf: description projectUrl count: 5 ]
		        on: NotFound
		        do: [ #(  ) ].
	tags ifEmpty: [
		self inform: 'No tag found in the clone of ' , description projectUrl.
		^ nil ].
	^ (self chooseTagOf: aSpec among: tags current: description version) ifNotNil: [ :tag |
		  BslSetProjectRepository project: aSpec name repository: (description withVersion: tag) asString ]
]

{ #category : 'private - tree' }
StBaselinerPresenter >> changedColor [
	"Orange reads on light and dark themes alike"

	^ Color orange
]

{ #category : 'accessing' }
StBaselinerPresenter >> changedNames [
	"The names of the elements changed since the baseline was read or saved, computed once per change of the document"

	^ changedNames ifNil: [ changedNames := Set new ]
]

{ #category : 'private - tree' }
StBaselinerPresenter >> childrenOf: anItem [

	^ anItem isString
		  ifTrue: [ self elementsIn: anItem ]
		  ifFalse: [ #(  ) ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> chooseTagOf: aSpec among: tagNames current: aVersion [
	"The tag the user chooses among tagNames, the most recent first, to pin aSpec to; nil when they cancel"

	^ self application newSelect
		  title: 'Baseliner';
		  message: ('Pin {1} (now {2}) to one of its most recent tags' format: {
			   aSpec name.
			   (aVersion ifNil: [ 'no version' ]) });
		  items: tagNames;
		  display: [ :each | each ];
		  openModal
]

{ #category : 'accessing - presenters' }
StBaselinerPresenter >> codeCheckBox [

	^ codeCheckBox
]

{ #category : 'private - tree' }
StBaselinerPresenter >> colorOf: anItem [
	"The color of its label: changedColor when its declaration changed since the baseline was read or saved, nil (the usual one) otherwise"

	(self isChanged: anItem) ifFalse: [ ^ nil ].
	^ self changedColor
]

{ #category : 'initialization' }
StBaselinerPresenter >> connectPresenters [

	profileList whenSelectedItemChangedDo: [ :each | self showProfile: each ].
	codeCheckBox whenChangedDo: [ self validateBaseline ].
	elementTree whenSelectedItemChangedDo: [ :each | self showElement: each ].
	elementTree whenActivatedDo: [ :selection | self elementActivated: selection selectedItem ].
	"Workaround for a Spec bug: the Morphic tree (SpMorphicTreeTableAdapter) loses a nested path selected before it is displayed with its roots expanded, and selects a root instead. So the default element is selected again once the tree is displayed"
	elementTree whenDisplayDo: [ self selectElementNamed: nil ].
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

{ #category : 'private - tree' }
StBaselinerPresenter >> defaultElementPath [
	"The path of the element selected when a baseline is shown: its first project, or its first package when it has no project"

	#( #projects #packages ) do: [ :category |
		(self elementsIn: category) ifNotEmpty: [ :elements | ^ self elementPathOf: elements first name ] ].
	^ #(  )
]

{ #category : 'layout' }
StBaselinerPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  add: (SpBoxLayout newLeftToRight
			   spacing: 10;
			   add: toolbar expand: false;
			   add: codeCheckBox
			   expand: false
			   fill: false
			   padding: 0;
			   add: editToolbar expand: false;
			   add: profileList withConstraints: [ :constraints | constraints width: 160 ];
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

{ #category : 'private - showing' }
StBaselinerPresenter >> documentChanged [
	"Mark the elements changed since the baseline was read or saved, show the tree of the new source under the same profile, validate it again, and enable undo and saving when there is something to undo or to save"

	changedNames := self model changedElementNames.
	self showProfile: self profile.
	self validateBaseline.
	self updateButtons
]

{ #category : 'private - release' }
StBaselinerPresenter >> documentToRelease [
	"The document to release: mine once saved when the user asks to save it, else the baseline as last saved, without my unsaved changes (a release commits the baseline of its clone). Nil when the user cancels the save"

	self model hasUnsavedChanges ifFalse: [ ^ self model ].
	(self application newConfirm
		 title: 'Baseliner: release';
		 label: 'The baseline has unsaved changes. Save them before opening the release tool?';
		 acceptLabel: 'Save and Open Releaser';
		 cancelLabel: 'Open Releaser';
		 openModal) ifFalse: [ ^ self model savedDocument ].
	self saveDocument.
	^ self model hasUnsavedChanges
		  ifTrue: [ nil ]
		  ifFalse: [ self model ]
]

{ #category : 'accessing' }
StBaselinerPresenter >> editToolbar [

	^ editToolbar
]

{ #category : 'private - tree' }
StBaselinerPresenter >> elementActivated: anItem [
	"A double click on a project opens its releaser"

	(anItem isNotNil and: [ anItem isString not and: [ anItem isProjectReferenceSpec ] ]) ifTrue: [ self openReleaseOf: anItem ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> elementMenu [
	"A menu with the actions on the selected element of the tree; for a project, also opening its releaser"

	| menu selected |
	menu := self newMenu.
	selected := elementTree selectedItem ifNil: [ ^ menu ].
	menu addGroup: [ :group |
		(self actionsFor: selected) do: [ :each |
			group addItem: [ :item |
				item
					name: each key;
					action: [ self previewAndApply: each value value ] ] ] ].
	(selected isString not and: [ selected isProjectReferenceSpec ]) ifTrue: [
		menu addGroup: [ :group |
			group addItem: [ :item |
				item
					name: 'Open Releaser';
					icon: (self iconNamed: #publish);
					help: 'Open the release tool on this project (also by double click)';
					action: [ self openReleaseOf: selected ] ] ] ].
	^ menu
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

{ #category : 'private - menus' }
StBaselinerPresenter >> findingMenuFor: aFinding [
	"A menu with the fixes of aFinding"

	| menu |
	menu := self newMenu.
	aFinding ifNil: [ ^ menu ].
	menu addGroup: [ :group |
		aFinding fixes do: [ :each |
			group addItem: [ :item |
				item
					name: each description;
					action: [ self previewAndApply: each ] ] ] ].
	^ menu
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

	self initializeToolbar.
	profileList := self newDropList
		               display: [ :each | each name ];
		               help: 'The platform whose packages, groups and projects the tree shows';
		               yourself.
	codeCheckBox := self newCheckBox
		                label: 'Vs Image';
		                help: 'Also compare the baseline with the code of its packages loaded in this image (level 2 checks)';
		                yourself.
	elementTree := self newTree
		               display: [ :each | self labelOf: each ];
		               displayIcon: [ :each | self iconOf: each ];
		               displayColor: [ :each | self colorOf: each ];
		               children: [ :each | self childrenOf: each ];
		               contextMenu: [ self elementMenu ];
		               yourself.
	detailsText := self newText
		               beNotEditable;
		               yourself.
	"The sources shown are methods of a BaselineOf class: styled as such, their pattern and their arguments are known"
	sourceCode := self newCode
		              beForBehavior: BaselineOf;
		              beNotEditable;
		              yourself.
	summaryLabel := self newLabel.
	findingTable := self newFindingTable.
	findingTable contextMenu: [ self findingMenuFor: findingTable selectedItem ]
]

{ #category : 'initialization' }
StBaselinerPresenter >> initializeToolbar [
	"Save and Undo have their own toolbar, laid out just after the Vs Image check box (defaultLayout), apart from the buttons reading a baseline"

	saveButton := self newToolbarButton
		              label: 'Save';
		              icon: (self iconNamed: #smallSave);
		              help:
			              'Write the changes back to the class or the file the baseline was read from. The changed elements are marked with *';
		              action: [ self saveDocument ];
		              disable;
		              yourself.
	undoButton := self newToolbarButton
		              label: 'Undo';
		              icon: (self iconNamed: #smallUndo);
		              help: 'Take back the last change of the baseline';
		              action: [ self undo ];
		              disable;
		              yourself.
	toolbar := self newToolbar
		           add: (self newToolbarButton
			            label: 'Open...';
			            icon: (self iconNamed: #open);
			            help: 'Open a baseline of the image (a BaselineOf class)';
			            action: [ self openFromImage ];
			            yourself);
		           add: (self newToolbarButton
			            label: 'From file...';
			            icon: (self iconNamed: #folder);
			            help: 'Open the Tonel file of a baseline (BaselineOfFoo.class.st), for a baseline that is not in the image';
			            action: [ self openFromFile ];
			            yourself);
		           add: (self newToolbarButton
			            label: 'Validate';
			            icon: (self iconNamed: #smallOk);
			            help: 'Check the baseline again under all its profiles';
			            action: [ self validateBaseline ];
			            yourself);
		           add: (self newToolbarButton
			            label: 'Release...';
			            icon: (self iconNamed: #publish);
			            help:
				            'Show which projects of this baseline and its dependencies need a release, and why the others cannot be released. Asks first whether to save the unsaved changes';
			            action: [ self openRelease ];
			            yourself);
		           yourself.
	editToolbar := self newToolbar
		               add: saveButton;
		               add: undoButton;
		               yourself
]

{ #category : 'initialization' }
StBaselinerPresenter >> initializeWindow: aWindowPresenter [

	super initializeWindow: aWindowPresenter.
	aWindowPresenter
		title: self windowTitle;
		initialExtent: 1000 @ 700
]

{ #category : 'private - tree' }
StBaselinerPresenter >> isChanged: anItem [

	^ anItem isString not and: [ self changedNames includes: anItem name ]
]

{ #category : 'private - details' }
StBaselinerPresenter >> kindOf: aSpec [

	aSpec isProjectReferenceSpec ifTrue: [ ^ 'Project' ].
	aSpec isPackageSpec ifTrue: [ ^ 'Package' ].
	^ 'Group'
]

{ #category : 'private - tree' }
StBaselinerPresenter >> labelOf: anItem [
	"Its name; for a project, followed by the version or branch its repository names, to spot it at once; followed by * when its declaration changed since the baseline was read or saved"

	anItem isString ifTrue: [ ^ anItem capitalized ].
	^ String streamContents: [ :stream |
		  stream nextPutAll: anItem name.
		  anItem isProjectReferenceSpec ifTrue: [
			  (self versionOf: anItem) ifNotNil: [ :pinned |
				  stream
					  nextPutAll: ' (';
					  nextPutAll: pinned;
					  nextPut: $) ] ].
		  (self isChanged: anItem) ifTrue: [ stream nextPutAll: ' *' ] ]
]

{ #category : 'initialization' }
StBaselinerPresenter >> modelChanged [
	"Show the profiles of the new document, the current Pharo first selected, and validate it"

	self model ifNil: [ ^ self ].
	changedNames := self model changedElementNames.
	profileList items: self model profiles.
	profileList selectItem: ((self model profiles includes: BslProfile current)
		 ifTrue: [ BslProfile current ]
		 ifFalse: [ self model profiles first ]).
	self validateBaseline.
	self updateButtons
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
StBaselinerPresenter >> openFileReference: aFileReference [

	[ self model: (BslBaselineDocument onTonelFile: aFileReference) ]
		on: BslInvalidBaseline
		do: [ :error | self inform: error messageText ]
]

{ #category : 'actions' }
StBaselinerPresenter >> openFromFile [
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
StBaselinerPresenter >> openFromImage [
	"Ask for a BaselineOf class of the image and show it"

	(self class chooseBaselineClassFrom: self) ifNotNil: [ :baselineClass | self model: (BslBaselineDocument onClass: baselineClass) ]
]

{ #category : 'actions' }
StBaselinerPresenter >> openRelease [
	"Open the release window of the baseline shown, its repositories read through my repository access. Answer its presenter, nil when the user cancels"

	^ self openReleaseWith: self repositoryAccess
]

{ #category : 'actions' }
StBaselinerPresenter >> openReleaseOf: aProjectSpec [
	"Open the release window of the project aProjectSpec, a dependency of the baseline shown (its menu, or a double click). Answer its presenter; nil, after telling the user, when its baseline is found neither in its clone nor in the image"

	^ (self releaseTreeOf: aProjectSpec)
		  ifNil: [
			  self inform: ('No baseline of {1} found, neither in a clone nor in the image' format: { aProjectSpec name }).
			  nil ]
		  ifNotNil: [ :tree | self openReleaseOn: tree ]
]

{ #category : 'private - release' }
StBaselinerPresenter >> openReleaseOn: aReleaseTree [
	"Build aReleaseTree, reading its repositories, then open its release window. Answer its presenter"

	| release |
	release := self instantiate: StBaselinerReleasePresenter on: (StBaselinerReleasePresenter build: aReleaseTree).
	release open.
	^ release
]

{ #category : 'actions' }
StBaselinerPresenter >> openReleaseWith: aRepositoryAccess [
	"Open the release window of the baseline shown, whose repositories are read through aRepositoryAccess. A release reads the baseline as saved: with unsaved changes, ask whether to save them first. Answer its presenter, nil when the user cancels"

	^ self openReleaseOn: (BslReleaseTree on: (self documentToRelease ifNil: [ ^ nil ]) access: aRepositoryAccess)
]

{ #category : 'actions' }
StBaselinerPresenter >> previewAndApply: aTransformation [
	"Show what aTransformation changes and apply it when the user accepts; say why when it does not apply"

	| preview dialog |
	aTransformation ifNil: [ ^ self ].
	preview := self instantiate: StBaselinerChangesPresenter.
	[ preview transformation: aTransformation document: self model ]
		on: BslTransformationRefused
		do: [ :error | ^ self inform: error messageText ].
	dialog := preview asModalWindow
		          addButton: 'Cancel' do: [ :window | window close ];
		          addDefaultButton: 'Apply' do: [ :window |
			          window
				          beOk;
				          close ];
		          yourself.
	dialog open.
	dialog isOk ifTrue: [ self applyTransformation: aTransformation ]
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

{ #category : 'private - release' }
StBaselinerPresenter >> releaseTreeOf: aProjectSpec [
	"The release tree of the project aProjectSpec: on its baseline at the head of its clone, as a release reads and commits it; else on its BaselineOf class loaded in the image. Nil when neither is found"

	(self repositoryDescriptionOf: aProjectSpec) ifNotNil: [ :description |
		([ self repositoryAccess baselineDocumentNamed: aProjectSpec name of: description projectUrl ]
			 on: NotFound
			 do: [ nil ]) ifNotNil: [ :document |
			^ BslReleaseTree on: document projectUrl: description projectUrl access: self repositoryAccess ] ].
	^ (self class environment classNamed: 'BaselineOf' , aProjectSpec name) ifNotNil: [ :baselineClass |
		  BslReleaseTree on: (BslBaselineDocument onClass: baselineClass) access: self repositoryAccess ]
]

{ #category : 'accessing' }
StBaselinerPresenter >> report [
	"The report of the last validation"

	^ report
]

{ #category : 'accessing' }
StBaselinerPresenter >> repositoryAccess [
	"How the repositories of the projects are read: their tags, their release"

	^ repositoryAccess ifNil: [ repositoryAccess := BslIcebergRepositoryAccess new ]
]

{ #category : 'accessing' }
StBaselinerPresenter >> repositoryAccess: aRepositoryAccess [

	repositoryAccess := aRepositoryAccess
]

{ #category : 'private - release' }
StBaselinerPresenter >> repositoryDescriptionOf: aProjectSpec [
	"The repository aProjectSpec declares, as a BslRepositoryDescription; nil when it declares none, or one not written type://owner/project"

	^ aProjectSpec referencedSpec repositoryDescriptions
		  ifEmpty: [ nil ]
		  ifNotEmpty: [ :descriptions | BslRepositoryDescription fromString: descriptions first ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> request: aString [

	^ self request: aString initialAnswer: ''
]

{ #category : 'private - menus' }
StBaselinerPresenter >> request: aString initialAnswer: anotherString [
	"What the user types, or nil when they cancel"

	^ self application newRequest
		  title: 'Baseliner';
		  label: aString;
		  text: anotherString;
		  openModal
]

{ #category : 'accessing' }
StBaselinerPresenter >> saveButton [

	^ saveButton
]

{ #category : 'private - showing' }
StBaselinerPresenter >> saveDescription [
	"What saving does, and a warning when the last validation found errors: they are saved too"

	| errors |
	errors := report errors size.
	^ String streamContents: [ :stream |
		  stream
			  nextPutAll: 'Save these changes to ';
			  nextPutAll: self model origin description;
			  nextPut: $..
		  errors isZero ifFalse: [
			  stream
				  nextPutAll: ' The baseline still has ';
				  nextPutAll: (self count: errors of: 'error');
				  nextPutAll: ': saving it anyway.' ] ]
]

{ #category : 'actions' }
StBaselinerPresenter >> saveDocument [
	"Show every changed method and write them back to where the baseline was read from when the user accepts; say why when it cannot be saved. A baseline with errors can be saved, after a warning"

	| preview dialog |
	self model hasUnsavedChanges ifFalse: [ ^ self ].
	preview := self instantiate: StBaselinerChangesPresenter.
	preview description: self saveDescription changes: self model unsavedChanges.
	dialog := preview asModalWindow
		          title: 'Baseliner: save';
		          addButton: 'Cancel' do: [ :window | window close ];
		          addDefaultButton: (report errors ifEmpty: [ 'Save' ] ifNotEmpty: [ 'Save anyway' ]) do: [ :window |
			          window
				          beOk;
				          close ];
		          yourself.
	dialog open.
	dialog isOk ifFalse: [ ^ self ].
	[ self model save ]
		on: BslCannotSave
		do: [ :error | ^ self inform: error messageText ].
	self documentChanged
]

{ #category : 'private - tree' }
StBaselinerPresenter >> selectElementNamed: aName [
	"Select the element aName when the tree shows it, otherwise the default element; nothing when there is none"

	| path |
	path := aName ifNil: [ #(  ) ] ifNotNil: [ self elementPathOf: aName ].
	path ifEmpty: [ path := self defaultElementPath ].
	path ifEmpty: [ ^ elementTree unselectAll ].
	elementTree selectPath: path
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
	"Show the packages, groups and projects of the baseline under aProfile; none when Metacello cannot read it there (the findings say why). The element selected before stays selected when it is still there, otherwise the default one is (selectElementNamed:)"

	| selectedName |
	selectedName := elementTree selectedItem ifNotNil: [ :item | item isString ifFalse: [ item name ] ].
	version := aProfile ifNotNil: [
		           [ self model versionFor: aProfile ]
			           on: Error
			           do: [ nil ] ].
	elementTree roots: self categories.
	elementTree expandRoots.
	self selectElementNamed: selectedName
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
StBaselinerPresenter >> undo [
	"Take back the last change of the baseline"

	self model undo.
	self documentChanged
]

{ #category : 'accessing - presenters' }
StBaselinerPresenter >> undoButton [

	^ undoButton
]

{ #category : 'private - showing' }
StBaselinerPresenter >> updateButtons [
	"Enable undo and saving when there is something to undo or to save, and mark the title while there is something to save"

	undoButton enabled: self model canUndo.
	saveButton enabled: (self model origin canSave and: [ self model hasUnsavedChanges ]).
	self withWindowDo: [ :window | window title: self windowTitle ]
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

{ #category : 'private - tree' }
StBaselinerPresenter >> versionOf: aProjectSpec [
	"The version or branch the repository of aProjectSpec names, 'default branch' when it names none; nil when it has no repository on a git hosting service"

	| description |
	description := self repositoryDescriptionOf: aProjectSpec.
	(description isNotNil and: [ #( 'github' 'gitlab' 'bitbucket' ) includes: description type ]) ifFalse: [ ^ nil ].
	^ description version ifNil: [ 'default branch' ]
]

{ #category : 'accessing' }
StBaselinerPresenter >> windowTitle [
	"Followed by * while the baseline has unsaved changes"

	^ self model ifNil: [ 'Baseliner' ] ifNotNil: [ :document |
		  String streamContents: [ :stream |
			  stream
				  nextPutAll: 'Baseliner: ';
				  nextPutAll: document baselineClassName.
			  document hasUnsavedChanges ifTrue: [ stream nextPutAll: ' *' ] ] ]
]
