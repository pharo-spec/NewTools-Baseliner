"
I am the Baseliner: a window to read, check and change a Metacello baseline (a `BaselineOf` class of the image).

My model is a `BslBaselineDocument`. I show, for the profile chosen in the drop list (a platform the baseline mentions), its projects, packages and groups in a tree; the declaration of the selected one; and, at the bottom, the findings of `BslValidator` concerning that profile, errors first, with a summary line counting them. Beside the tree, a list shows the packages and groups needing the selected element, directly or through which others (`BslRequirementGraph`); selecting one shows its declaration, double-clicking it selects it in the tree, and its context menu is the one it has in the tree. A search field below the tree keeps only the packages, groups and projects whose name contains its text. ""Unused on disk"", beside ""Dependents"", unchecked by default, runs `BslUnusedPackageOnDiskCheck`, an optional check that no validator runs unless asked (not the release either): checked, the packages on disk in the repository that the baseline never declares are reported. The Refresh button, at the right of the toolbar, reads the baseline class again (changed in a browser or by a load) and checks it again. In the tree, those naming it are in bold, those needing it through others in italic. A finding of an unused requirement or of a requirement cycle can be ignored, ""Ignore alert"" (`BslWrongFindings`): the validator leaves it out, here and in the release. The marks ""wrong"" and ""not relevant"" are kept in the image across openings; ""Flush marks"", right of ""All"", enabled when there are some, forgets those of this baseline. ""All"", beside the summary, lists the findings of every element; unchecked, only those about the element selected in the tree. Selecting a finding selects its code in the source, and a wrench in its Fix column tells that its context menu can solve it. Validation runs under the selected profile only. Under the profile of this image it also runs the level 2 checks, which compare the baseline with the code of its packages loaded in the image (dependencies computed by the Package Analyser, `StPackageRelationGraph`, through `BslCodeDependencies`): a missing or indirect require, an unused one. Under another profile only the baseline itself is checked, and a warning beside the profile list says so: to check another platform, load the baseline in that Pharo. ""Release..."" opens the release window of the baseline (`StBaselinerReleasePresenter`).

## Examples

```
StBaselinerPresenter exampleWithProblems.
StBaselinerPresenter exampleBaseliner
```

## Design Rationale

- I change the baseline only through transformations (`BslTransformation`): the fixes of a finding (its context menu) and the actions on an element of the tree (its context menu, asking what they need). Each one is previewed (`StBaselinerChangesPresenter`) before it is applied. Applying it writes the methods it changes to the baseline class at once, and ""Undo"" compiles them back: there is no Save, and nothing waits in the window, so a release, a browser or a commit always sees the baseline as shown. When the class was changed elsewhere since it was read, applying or undoing says so and changes nothing: Refresh reads it again. A baseline given as text only keeps its changes in the window.
- The tree is computed from the version spec of the selected profile, so an element declared only for another platform is shown only under that profile. When Metacello cannot read the baseline under a profile, the tree is empty and the findings say why.
- The baseline is validated under the profile shown only, again each time another profile is chosen: the code loaded is the one of this image, so only its profile can be compared with the code.
- The context menu of an element browses the `BaselineOf` class of the image named like the baseline, on the method declaring the element. The context menu of a finding about a project also acts on the clone of its repository: it clones it when this machine has none, otherwise it updates it (fetch) and pins the project to one of its recent tags. The menu of a missing doit also defines the method: the system browser opens on the baseline class of the image, on a new method with the selector and its arguments, not compiled (`openMethodTemplate:in:`).
- ""Dependents"", above the tree, shows under each project the projects its own baseline declares, transitively (`BslDependencyNode`), in the style `baselinerDependency` (shaded): they cannot be edited here. My colors are styles that `StBaselinerStyleContributor` adds to the Pharo application. They are read from the `BaselineOf` classes loaded in the image (`baselineEnvironment`), never from clones or tags, under the profile shown. A project whose baseline is not loaded, cannot be read, or closes a cycle is marked so (`[not loaded]`, `[no readable baseline]`, `[cycle]`) and has no children; `[not loaded]` is shown even without Dependents, since such a project has no ""Edit baseline"" either. These projects belong to other baselines: they are shown and browsed, never changed.
- Level 2 always runs under the profile of this image: the baseline edited is meant to be loaded in it. `codeOrganizer:` gives another package organizer, or nil to compare with no code (the tests do so).

## Usage

1. `StBaselinerPresenter class>>openOn:` (a document) and `StBaselinerPresenter class>>openOnClass:` (a `BaselineOf` class) open me in the Pharo application; the ""Baseline Editor"" item of the Sources menu of the world (`menuCommandOn:`, just after the Git Repositories Browser) asks for a `BaselineOf` class first (`openChoosingBaseline`). The ""Open..."" button replaces my document by one on a `BaselineOf` class chosen in a `StBrowserSearchPresenter`.
2. Each new document (`model:`) refills the profiles and validates it again, and its first project is selected (its first package when it has none); after an edit or a change of profile, the selected element stays selected while it is still there; ""Validate"" validates again the current one.
3. `previewAndApply:` shows a transformation and applies it when accepted; `applyTransformation:` applies it at once; both show the changed method, the new tree and the new findings. `undo` takes back the last one.
4. `applyTransformation:` and `undo` write to the baseline class through the document; the Undo button is enabled when there is something to undo.
5. `report` answers the `BslValidationReport` of the last validation, under the selected profile.

## Implementation Notes

- The categories of the tree (`#projects`, `#packages`, `#groups`) are its roots; their children are the specs of the version (`elementsIn:`), so the tree holds Metacello specs and symbols, and, below the projects when Dependents is checked, `BslDependencyNode`s (`isDependency:`). The nodes of the projects of the baseline are kept (`dependencyNodeOf:`) until the profile or the document changes, so each baseline of the image is read once.
- The declaration of an element is found by name in the document (`declarationsNamed:in:`), not in the spec: specs do not know where they were declared.
"
Class {
	#name : 'StBaselinerPresenter',
	#superclass : 'SpPresenterWithModel',
	#instVars : [
		'toolbar',
		'profileList',
		'elementTree',
		'sourceCode',
		'findingTable',
		'report',
		'version',
		'summaryLabel',
		'undoButton',
		'editToolbar',
		'repositoryAccess',
		'baselineEnvironment',
		'dependencyNodes',
		'dependentsCheckBox',
		'allCheckBox',
		'requirementGraph',
		'requirerLengths',
		'requirerList',
		'baselineLabel',
		'codeOrganizer',
		'profileWarningLabel',
		'filterInput',
		'unusedOnDiskCheckBox',
		'flushMarksButton'
	],
	#classInstVars : [
		'irrelevantUnloadedPackages'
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

{ #category : 'not relevant findings' }
StBaselinerPresenter class >> ignorableKinds [
	"The kinds of finding the user may ignore with 'Ignore alert' (BslWrongFindings): the validator then leaves them out, here and in the release"

	^ #( #unusedRequirement #requirementCycle )
]

{ #category : 'instances' }
StBaselinerPresenter class >> instanceWithProblems [

	<sampleInstance>
	^ self newApplication: SpApplication new model: BslBaselineDocument instanceWithProblems
]

{ #category : 'not relevant findings' }
StBaselinerPresenter class >> irrelevantUnloadedPackages [
	"From the name of a baseline class to the names of its packages whose #unloadedPackage finding was marked as not relevant: kept in the image, so a Baseliner opened again on the baseline still hides them"

	^ irrelevantUnloadedPackages ifNil: [ irrelevantUnloadedPackages := Dictionary new ]
]

{ #category : 'not relevant findings' }
StBaselinerPresenter class >> irrelevantUnloadedPackagesOf: aBaselineClassName [

	^ self irrelevantUnloadedPackages at: aBaselineClassName ifAbsentPut: [ Set new ]
]

{ #category : 'world menu' }
StBaselinerPresenter class >> menuCommandOn: aBuilder [
	"The Baseline Editor in the Versioning group of the Sources menu, just after the Git Repositories Browser"

	<worldMenu>
	(aBuilder item: #'Baseline Editor')
		parent: #Versioning;
		order: 1.1;
		iconName: #configuration;
		help: 'Read, check and change a baseline (a BaselineOf class) of the image';
		action: [ self openChoosingBaseline ]
]

{ #category : 'opening' }
StBaselinerPresenter class >> openChoosingBaseline [
	"Ask for a BaselineOf class of the image and open a Baseliner on it; nothing when cancelled"

	(self chooseBaselineClassFrom: (SpPresenter newApplication: StPharoApplication current)) ifNotNil: [ :baselineClass |
		self openOnClass: baselineClass ]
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

{ #category : 'not relevant findings' }
StBaselinerPresenter class >> resetIrrelevantUnloadedPackages [

	irrelevantUnloadedPackages := nil
]

{ #category : 'private - menus' }
StBaselinerPresenter >> actionsFor: anItem [
	"Associations from a label to a block answering the transformation to apply on anItem, or nil when the user cancels. None for a dependency: it belongs to another baseline"

	(self isDependency: anItem) ifTrue: [ ^ #(  ) ].
	anItem isSymbol ifTrue: [ ^ self actionsForCategory: anItem ].
	anItem isProjectReferenceSpec ifTrue: [ ^ self actionsForProject: anItem ].
	anItem isPackageSpec ifTrue: [ ^ self actionsForPackage: anItem ].
	^ self actionsForGroup: anItem
]

{ #category : 'private - menus' }
StBaselinerPresenter >> actionsForCategory: aCategory [
	"The actions of the category, then cleaning the old Pharo versions, which acts on the whole baseline"

	^ (self ownActionsForCategory: aCategory) copyWith: self cleanPharoVersionsAction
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
	"The actions on the project aSpec. Cleaning, the removal of the source folder and the change of version apply to every declaration loading the same baseline class (linkedSpecsOf:), so that they stay in step. Shown only when they apply: Cleaning (project:with: instead of baseline:with:, no source folder), removing the source folder, declaring it with project:with:, declaring a copy on its own"

	| name repository cleaning removePath className actions |
	name := aSpec name.
	repository := self repositoryOf: aSpec.
	className := aSpec referencedSpec className ifNil: [ name ].
	cleaning := self
		            transformationOnLinked: aSpec
		            with: [ :each | self cleaningTransformationOf: each ]
		            description: 'Clean the declarations of ' , className.
	removePath := self
		              transformationOnLinked: aSpec
		              with: [ :each | self removePathTransformationOf: each ]
		              description: 'Remove the source folder from the repositories of ' , className.
	actions := OrderedCollection new.
	cleaning ifNotNil: [ actions add: 'Cleaning' -> [ cleaning ] ].
	actions add: 'Set the repository...' -> [
		(self request: 'Repository of the project, with a version' initialAnswer: (repository ifNil: [ '' ])) ifNotNil: [ :newRepository |
			BslSetProjectRepository project: name repository: newRepository ] ].
	removePath ifNotNil: [ actions add: 'Remove the source folder from the repository' -> [ removePath ] ].
	(self isDeclaredWithBaseline: name) ifTrue: [
		actions add: 'Declare with project:with: instead of baseline:with:' -> [ BslDeclareWithProject project: name ] ].
	(self isCopy: name) ifTrue: [
		actions add: 'Declare the copy on its own (className: and repository:)' -> [ BslExpandProjectCopy project: name ] ].
	actions
		add: 'Change the version...' -> [ self changeTagTransformationFor: aSpec ];
		add: 'Groups to load...' -> [
			(self
				 request: 'Groups of the project to load, separated by spaces; none for its default group'
				 initialAnswer: (' ' join: (aSpec referencedSpec loads ifNil: [ #(  ) ]))) ifNotNil: [ :text |
					BslSetProjectLoads project: name loads: (text substrings: ' ') ] ];
		add: 'Remove the project' -> [ BslRemoveProject name: name ].
	^ actions asArray
]

{ #category : 'private - menus' }
StBaselinerPresenter >> addBaselineToolsGroupTo: aMenu [
	"Analysing the dependencies of the packages of the baseline, and browsing the baseline class when the image has it"

	aMenu addGroup: [ :group |
		group addItem: [ :item |
			item
				name: 'Analyse the dependencies of the baseline';
				icon: (self iconNamed: #package);
				help: 'Open the Dependency Analyser on the packages of the baseline loaded in the image';
				action: [ self openDependencyAnalyser ] ].
		self imageBaselineClass ifNotNil: [ :aClass |
			group addItem: [ :item |
				item
					name: 'Browse ' , aClass name;
					icon: (self iconNamed: #smallSystemBrowser);
					help: 'Browse the baseline class';
					action: [ aClass browse ] ] ] ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> addBrowseGroupTo: aMenu for: anItem [
	"Browsing the baseline class of anItem, when the image has it, and, for a package loaded in the image, the package itself"

	| aClass browsablePackage |
	aClass := self classToBrowseFor: anItem.
	browsablePackage := self loadedPackageOf: anItem.
	(aClass isNil and: [ browsablePackage isNil ]) ifTrue: [ ^ self ].
	aMenu addGroup: [ :group |
		browsablePackage ifNotNil: [
			group addItem: [ :item |
				item
					name: 'Browse package ' , anItem name;
					icon: (self iconNamed: #package);
					help: 'Browse the package in the system browser';
					action: [ browsablePackage browse ] ] ].
		aClass ifNotNil: [
			group addItem: [ :item |
				item
					name: 'Browse ' , aClass name;
					icon: (self iconNamed: #smallSystemBrowser);
					help: 'Browse the baseline class, on the method declaring this element';
					action: [ self browseBaselineClassOf: anItem ] ] ] ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> addEditBaselineGroupTo: aMenu for: anItem [
	"Editing the baseline of anItem in another Baseliner, when anItem is a project whose baseline is loaded"

	(self baselineClassOfProject: anItem) ifNotNil: [ :aClass |
		aMenu addGroup: [ :group |
			group addItem: [ :item |
				item
					name: 'Edit baseline';
					icon: (self iconNamed: #configuration);
					help: ('Open the Baseline Editor on {1}' format: { aClass name });
					action: [ self editBaselineOf: aClass ] ] ] ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> addIcebergGroupTo: aMenu for: anItem [
	"For a project whose baseline is not loaded in the image (a project of my baseline or a dependency), opening the main window of Iceberg, to clone or load it; its clone selected when there is one"

	| isProject |
	isProject := (self isDependency: anItem) or: [
		             anItem isNotNil and: [ anItem isString not and: [ anItem isProjectReferenceSpec ] ] ].
	(isProject and: [ (self baselineClassOfProject: anItem) isNil ]) ifFalse: [ ^ self ].
	aMenu addGroup: [ :group |
		group addItem: [ :item |
			item
				name: 'Open Iceberg';
				icon: (self iconNamed: #git);
				help: 'Its baseline is not loaded: open the Iceberg repositories window, its clone selected when there is one, to load it';
				action: [ self openIcebergOn: anItem ] ] ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> addReleaserGroupTo: aMenu for: anItem [
	"Opening the releaser, when anItem is a project of the baseline"

	(self isReleasable: anItem) ifFalse: [ ^ self ].
	aMenu addGroup: [ :group |
		group addItem: [ :item |
			item
				name: 'Open Releaser';
				icon: (self iconNamed: #publish);
				help: 'Open the release tool on this project (also by double click)';
				action: [ self openReleaseOf: anItem ] ] ]
]

{ #category : 'accessing' }
StBaselinerPresenter >> allCheckBox [

	^ allCheckBox
]

{ #category : 'actions' }
StBaselinerPresenter >> applyTransformation: aTransformation [
	"Change the baseline with aTransformation, written at once to the baseline class, then show the changed method, the new tree and the new findings. Say why when the class refuses it (changed elsewhere since it was read)"

	| changes |
	changes := aTransformation changesIn: self model.
	[ self model apply: aTransformation ]
		on: BslCannotSave
		do: [ :error | ^ self inform: error messageText ].
	self documentChanged.
	changes ifNotEmpty: [ sourceCode text: (self model sourceOf: changes first selector) ]
]

{ #category : 'private - tree' }
StBaselinerPresenter >> backgroundColorOf: anItem [
	"The background of anItem in the tree: that of the style baselinerDependency for a project of another baseline (Dependents), which cannot be edited here; nil (the usual one) for the elements of the baseline"

	(self isDependency: anItem) ifFalse: [ ^ nil ].
	^ self dependencyBackgroundColor
]

{ #category : 'private - browsing' }
StBaselinerPresenter >> baselineClassNameOf: aProjectSpec [
	"The name of the BaselineOf class the project aProjectSpec loads: its className, which Metacello resolves for a copy and a project:with:, BaselineOf<name> otherwise"

	^ aProjectSpec referencedSpec className ifNil: [ 'BaselineOf' , aProjectSpec name ]
]

{ #category : 'private - browsing' }
StBaselinerPresenter >> baselineClassNamed: aSymbol [
	"The BaselineOf class named aSymbol in my baseline environment, nil when it has none"

	^ self baselineEnvironment
		  at: aSymbol
		  ifPresent: [ :aClass | (aClass isClass and: [ aClass inheritsFrom: BaselineOf ]) ifTrue: [ aClass ] ]
]

{ #category : 'private - browsing' }
StBaselinerPresenter >> baselineClassOfProject: anItem [
	"The BaselineOf class of the image of the project anItem (a project of my baseline or a dependency), nil when anItem is not a project or its baseline is not loaded"

	(self isDependency: anItem) ifTrue: [ ^ anItem baselineClass ].
	(anItem isNil or: [ anItem isString or: [ anItem isProjectReferenceSpec not ] ]) ifTrue: [ ^ nil ].
	^ self baselineClassNamed: (self baselineClassNameOf: anItem) asSymbol
]

{ #category : 'accessing' }
StBaselinerPresenter >> baselineEnvironment [
	"Where the BaselineOf classes of the image are looked up: the class to browse, and the baselines of the dependencies"

	^ baselineEnvironment ifNil: [ baselineEnvironment := self class environment ]
]

{ #category : 'accessing' }
StBaselinerPresenter >> baselineEnvironment: anEnvironment [

	baselineEnvironment := anEnvironment.
	dependencyNodes := nil
]

{ #category : 'accessing' }
StBaselinerPresenter >> baselineLabel [

	^ baselineLabel
]

{ #category : 'private - menus' }
StBaselinerPresenter >> baselinePackageNamesInImage [
	"The names of the packages of the baseline, under the profile shown, that the image has"

	^ ((self elementsIn: #packages) collect: [ :each | each name ]) select: [ :each | self packageOrganizer hasPackage: each ]
]

{ #category : 'actions' }
StBaselinerPresenter >> browseBaselineClass [
	"Browse the baseline class of the selected element, on the method declaring it when it has one"

	self browseBaselineClassOf: elementTree selectedItem
]

{ #category : 'actions' }
StBaselinerPresenter >> browseBaselineClassOf: anItem [
	"Browse the baseline class of anItem, on the method declaring it when it has one"

	| aClass selector |
	aClass := (self classToBrowseFor: anItem) ifNil: [ ^ self ].
	selector := self declarationSelectorOf: anItem.
	(selector isNotNil and: [ aClass includesSelector: selector ]) ifTrue: [ ^ (aClass >> selector) browse ].
	aClass browse
]

{ #category : 'private - menus' }
StBaselinerPresenter >> browseUserActionsFor: aFinding [
	"For an unused requirement: browsing the package declaring it, and the dependants of the package required (as 'Browse dependants' in the package pane of Calypso), to see who really uses it. Each one only when its package is loaded"

	| actions required |
	aFinding kind = #unusedRequirement ifFalse: [ ^ #(  ) ].
	actions := OrderedCollection new.
	(self packageOrganizer hasPackage: aFinding subject) ifTrue: [
		actions
			add: ('Browse package ''{1}''' format: { aFinding subject }) -> [ (self packageOrganizer packageNamed: aFinding subject) browse ];
			add: ('Analyse the dependencies of ''{1}''' format: { aFinding subject })
				-> [ (StPackageAnalyzerPresenter onPackagesNamed: { aFinding subject }) open ] ].
	required := self requiredPackageOf: aFinding.
	(required notNil and: [ self packageOrganizer hasPackage: required ]) ifTrue: [
		actions add: ('Browse dependants of ''{1}''' format: { required })
			-> [ (StPackageDependenciesPresenter onDependantsOfPackagesNamed: { required }) open ] ].
	^ actions asArray
]

{ #category : 'private - tree' }
StBaselinerPresenter >> categories [

	^ #( #projects #packages #groups )
]

{ #category : 'private - requirers' }
StBaselinerPresenter >> chainLengthOfRequirer: anItem [
	"The length of the chain from anItem to the element selected in the tree when anItem needs it (2 when it names it), nil otherwise"

	(anItem isString or: [ self isDependency: anItem ]) ifTrue: [ ^ nil ].
	^ self requirerLengths at: anItem name ifAbsent: [ nil ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> changeTagTransformationFor: aSpec [
	"The transformation pinning the project aSpec, and every declaration loading the same baseline class (linkedSpecsOf:), to a tag chosen among the most recent of its repository, or nil when the user cancels or its repository has no tags to offer"

	| description tags |
	description := self repositoryDescriptionOf: aSpec.
	description ifNil: [
		self inform: aSpec name , ' has no repository of the form type://owner/project'.
		^ nil ].
	tags := [ self repositoryAccess recentTagNamesOf: description projectUrl count: 5 ]
		        on: NotFound
		        do: [ #(  ) ].
	tags ifEmpty: [
		self inform: 'No version found in the clone of ' , description projectUrl.
		^ nil ].
	^ (self chooseTagOf: aSpec among: tags current: description version) ifNotNil: [ :tag |
		  self
			  transformationOnLinked: aSpec
			  with: [ :each |
				  (self repositoryDescriptionOf: each) ifNotNil: [ :eachDescription |
					  BslSetProjectRepository project: each name repository: (eachDescription withVersion: tag) asString ] ]
			  description: ('Pin {1} to {2}' format: {
				   aSpec referencedSpec className.
				   tag }) ]
]

{ #category : 'private - validating' }
StBaselinerPresenter >> checks [
	"The default checks, and the unused-on-disk one only when its check box is checked"

	unusedOnDiskCheckBox state ifTrue: [ ^ BslCheck defaultChecks , { BslUnusedPackageOnDiskCheck new } ].
	^ BslCheck defaultChecks
]

{ #category : 'private - tree' }
StBaselinerPresenter >> childrenOf: anItem [
	"The elements of a category whose name matches the filter; when Dependents is checked, the projects declared by the baseline of a project, read from the image"

	anItem isString ifTrue: [ ^ (self elementsIn: anItem) select: [ :each | self matchesFilter: each ] ].
	^ (self nodeOf: anItem) ifNil: [ #(  ) ] ifNotNil: [ :node | node children ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> choosePharoVersionToKeep [
	"The Pharo version the user chooses: what the baseline declares for the older ones is removed; nil when they cancel"

	| versions |
	versions := self pharoVersionsToKeep.
	versions ifEmpty: [
		self inform: 'The baseline mentions no Pharo version older than another'.
		^ nil ].
	^ self application newSelect
		  title: 'Baseliner';
		  message: 'Keep the Pharo versions from this one on: what the baseline declares only for the older ones is removed';
		  items: versions;
		  display: [ :each | each ];
		  openModal
]

{ #category : 'private - menus' }
StBaselinerPresenter >> chooseTagOf: aSpec among: tagNames current: aVersion [
	"The tag the user chooses among tagNames, the most recent first, to pin aSpec to; nil when they cancel"

	^ self application newSelect
		  title: 'Baseliner';
		  message: ('Pin {1} (now {2}) to one of its most recent versions' format: {
			   aSpec name.
			   (aVersion ifNil: [ 'no version' ]) });
		  items: tagNames;
		  display: [ :each | each ];
		  openModal
]

{ #category : 'private - browsing' }
StBaselinerPresenter >> classToBrowseFor: anItem [
	"The baseline class the element menu of anItem browses: the one of the project for a dependency, mine otherwise; nil when the image has none"

	^ (self isDependency: anItem)
		  ifTrue: [ anItem baselineClass ]
		  ifFalse: [ self imageBaselineClass ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> cleanPharoVersionsAction [
	"The menu item cleaning the old Pharo versions: on the menu of every category, since it acts on the whole baseline"

	^ 'Clean the old Pharo versions...'
	  -> [ self choosePharoVersionToKeep ifNotNil: [ :each | BslRemovePharoVersions keeping: each ] ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> cleaningTransformationOf: aSpec [
	"Cleaning the declaration of aSpec: project:with: instead of baseline:with:, and no source folder; nil when it is clean"

	^ (self isDeclaredWithBaseline: aSpec name)
		  ifTrue: [ BslDeclareWithProject project: aSpec name removingPath: true ]
		  ifFalse: [ self removePathTransformationOf: aSpec ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> cloneActionsFor: aFinding [
	"Associations from a label to a block acting on the clone of the project aFinding is about: cloning its repository when this machine has no clone, otherwise updating it and pinning the project to one of its tags. None when aFinding is not about a project with a repository type://owner/project"

	^ (self repositoryActionsFor: aFinding) , (self pinActionsFor: aFinding)
]

{ #category : 'actions' }
StBaselinerPresenter >> cloneRepositoryOf: aProjectSpec [
	"Clone the repository of the project aProjectSpec, so that its tags can be read"

	(self repositoryDescriptionOf: aProjectSpec) ifNotNil: [ :description |
		[ self repositoryAccess clone: description projectUrl ]
			on: Error
			do: [ :error |
				self inform: ('Cannot clone {1}: {2}' format: {
					 description projectUrl.
					 error messageText }) ] ]
]

{ #category : 'accessing' }
StBaselinerPresenter >> codeOrganizer: aPackageOrganizer [
	"Compare the baseline with the code of the packages of aPackageOrganizer, the one of the image by default; nil to compare it with no code (tests)"

	codeOrganizer := aPackageOrganizer.
	self validateBaseline
]

{ #category : 'initialization' }
StBaselinerPresenter >> connectElementTree [

	elementTree whenSelectedItemChangedDo: [ :each |
		self showElement: each.
		self showRequirersOfSelection ].
	elementTree whenActivatedDo: [ :selection | self elementActivated: selection selectedItem ].
	"Workaround for a Spec bug: the Morphic tree (SpMorphicTreeTableAdapter) loses a nested path selected before it is displayed with its roots expanded, and selects a root instead. So the default element is selected again once the tree is displayed"
	elementTree whenDisplayDo: [ self selectElementNamed: nil ].
	requirerList whenSelectedItemChangedDo: [ :chain | chain ifNotNil: [ self showDeclarationOf: chain first ] ].
	requirerList whenActivatedDo: [ :selection | selection selectedItem ifNotNil: [ :chain | self selectElementNamed: chain first ] ]
]

{ #category : 'initialization' }
StBaselinerPresenter >> connectPresenters [

	profileList whenSelectedItemChangedDo: [ :each |
		self validateBaseline.
		self showProfile: each ].
	dependentsCheckBox whenChangedDo: [ self showProfile: self profile ].
	unusedOnDiskCheckBox whenChangedDo: [ self validateBaseline ].
	allCheckBox whenChangedDo: [ self showFindings ].
	filterInput whenTextChangedDo: [ self refreshTree ].
	self connectElementTree.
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

{ #category : 'private - browsing' }
StBaselinerPresenter >> declarationSelectorOf: anItem [
	"The selector of the method declaring anItem under the shown profile; nil for a category, a dependency or an element without declaration"

	(anItem isNil or: [ anItem isString or: [ self isDependency: anItem ] ]) ifTrue: [ ^ nil ].
	^ (self model declarationsNamed: anItem name in: self profile)
		  ifEmpty: [ nil ]
		  ifNotEmpty: [ :declarations | declarations first location selector ]
]

{ #category : 'private - tree' }
StBaselinerPresenter >> defaultElementPath [
	"The path of the element selected when a baseline is shown: its first project, or its first package when it has no project"

	#( #projects #packages ) do: [ :category |
		(self childrenOf: category) ifNotEmpty: [ :elements | ^ self elementPathOf: elements first name ] ].
	^ #(  )
]

{ #category : 'layout' }
StBaselinerPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  add: (SpBoxLayout newLeftToRight
			   spacing: 10;
			   add: toolbar expand: false;
			   add: editToolbar expand: false;
			   add: profileList withConstraints: [ :constraints | constraints width: 160 ];
			   add: profileWarningLabel;
			   yourself)
		  expand: false;
		  add: (SpPanedLayout newTopToBottom
			   positionOfSlider: 65 percent;
			   add: (SpPanedLayout newLeftToRight
				    positionOfSlider: 30 percent;
				    add: (SpBoxLayout newTopToBottom
					     add: (SpBoxLayout newLeftToRight
						      spacing: 10;
						      add: dependentsCheckBox expand: false;
						      add: unusedOnDiskCheckBox expand: false;
						      yourself)
					     expand: false;
					     add: baselineLabel expand: false;
					     add: elementTree;
					     add: filterInput expand: false;
					     yourself);
				    add: (SpPanedLayout newTopToBottom
					     positionOfSlider: 30 percent;
					     add: requirerList;
					     add: sourceCode;
					     yourself);
				    yourself);
			   add: (SpBoxLayout newTopToBottom
				    add: (SpBoxLayout newLeftToRight
					     spacing: 10;
					     add: summaryLabel expand: false;
					     add: allCheckBox expand: false;
					     add: flushMarksButton expand: false;
					     yourself)
				    expand: false;
				    add: findingTable;
				    yourself);
			   yourself);
		  yourself
]

{ #category : 'private - menus' }
StBaselinerPresenter >> defineMethodActionsFor: aFinding [
	"Associations from a label to a block opening the code browser on the baseline class of the image with a new method for each missing doit of aFinding (its removal fixes say which), not compiled: the user writes its body and accepts it. None when the image has no baseline class"

	| baselineClass |
	baselineClass := self imageBaselineClass ifNil: [ ^ #(  ) ].
	^ aFinding fixes select: [ :each | each class == BslRemoveLoadDoIt ] thenCollect: [ :each |
		  ('Define the method #{1}' format: { each doIt })
		  -> [ self openMethodTemplate: (self methodTemplateFor: each) in: baselineClass ] ]
]

{ #category : 'private - tree' }
StBaselinerPresenter >> dependencyBackgroundColor [
	"The background of the style baselinerDependency; nil when my application has no such style"

	^ (self drawStyleNamed: 'baselinerDependency') ifNotNil: [ :draw | draw backgroundColor ]
]

{ #category : 'private - dependents' }
StBaselinerPresenter >> dependencyNodeOf: aProjectSpec [
	"The node reading, from the image, the dependencies of the project aProjectSpec of my baseline, under the profile shown. Kept until the profile, the document or the environment changes"

	dependencyNodes ifNil: [ dependencyNodes := Dictionary new ].
	^ dependencyNodes at: aProjectSpec name ifAbsentPut: [
		  BslDependencyNode
			  spec: aProjectSpec
			  ancestors: { (self model baselineClassName allButFirst: 'BaselineOf' size) }
			  environment: self baselineEnvironment
			  profile: self profile ]
]

{ #category : 'accessing - presenters' }
StBaselinerPresenter >> dependentsCheckBox [

	^ dependentsCheckBox
]

{ #category : 'private - showing' }
StBaselinerPresenter >> documentChanged [
	"Show the tree of the new source under the same profile, validate it again, and enable undo when there is something to undo"

	self showProfile: self profile.
	self validateBaseline.
	self updateButtons
]

{ #category : 'private - tree' }
StBaselinerPresenter >> drawStyleNamed: aString [
	"The drawing properties of the style class aString in the stylesheet of my application (StBaselinerStyleContributor adds mine to the Pharo application); nil when it has none. A tree cannot style its rows: its color blocks read them"

	| styleClass |
	styleClass := self application styleSheet flattenClasses detect: [ :each | each fullName = aString ] ifNone: [ ^ nil ].
	^ styleClass properties detect: [ :each | each class == SpDrawStyle ] ifNone: [ nil ]
]

{ #category : 'actions' }
StBaselinerPresenter >> editBaselineOf: aBaselineClass [
	"Open another Baseliner on aBaselineClass, the baseline of a project of mine"

	^ self class openOnClass: aBaselineClass
]

{ #category : 'accessing' }
StBaselinerPresenter >> editToolbar [

	^ editToolbar
]

{ #category : 'private - tree' }
StBaselinerPresenter >> elementActivated: anItem [
	"A double click on a project opens its releaser"

	(self isReleasable: anItem) ifTrue: [ self openReleaseOf: anItem ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> elementMenu [
	"A menu with the actions on the selected element of the tree"

	^ self menuFor: elementTree selectedItem
]

{ #category : 'private - tree' }
StBaselinerPresenter >> elementNamed: aName [
	"The package, group or project of the profile shown named aName; nil when there is none"

	^ (self categories flatCollect: [ :each | self elementsIn: each ]) detect: [ :each | each name = aName ] ifNone: [ nil ]
]

{ #category : 'private - tree' }
StBaselinerPresenter >> elementPathOf: aName [
	"The path in the tree of the element named aName: the index of its category, then its index there"

	self categories doWithIndex: [ :category :index |
		(self childrenOf: category) doWithIndex: [ :each :elementIndex |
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

{ #category : 'private - requirers' }
StBaselinerPresenter >> elementTreeHelp [
	"The tooltip of the tree: what bold and italic say about the element selected"

	^ 'Select an element to see who needs it.
Bold: names the selected element in its requires: (or in its members, for a group).
Italic: needs it only through other elements.'
]

{ #category : 'private' }
StBaselinerPresenter >> elementTreeHelpOf: someChains [
	"The tooltip of the tree once an element is selected: one line per element needing it, saying whether it depends on it directly (bold) or through which element (italic)"

	| seen lines |
	someChains ifEmpty: [ ^ self elementTreeHelp ].
	seen := Set new.
	lines := OrderedCollection new.
	someChains do: [ :chain |
		(seen includes: chain first) ifFalse: [
			seen add: chain first.
			lines add: (chain size = 2
				 ifTrue: [
					 '{1} depends directly on {2} (bold)' format: {
						 chain first.
						 chain last } ]
				 ifFalse: [
					 '{1} depends on {2} through {3} (italic)' format: {
						 chain first.
						 chain last.
						 chain second } ]) ] ].
	^ String cr join: lines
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

{ #category : 'private - tree' }
StBaselinerPresenter >> expandTree [
	"Open the categories, and when Dependents is checked, every project below them, transitively"

	self showsDependents ifTrue: [ ^ elementTree expandAll ].
	elementTree expandRoots
]

{ #category : 'private - menus' }
StBaselinerPresenter >> explainFinding: aFinding [
	"Open a window with the explanation of aFinding: what it means, why and what to do"

	^ (self newText
		   text: aFinding explanation;
		   beNotEditable;
		   yourself) open
		  title: 'Explain: ' , aFinding kind;
		  resize: 560 @ 320;
		  yourself
]

{ #category : 'accessing' }
StBaselinerPresenter >> filterInput [

	^ filterInput
]

{ #category : 'private - menus' }
StBaselinerPresenter >> findingMenuFor: aFinding [
	"A menu explaining aFinding, with its fixes, the actions solving it without changing the baseline: on the clone of its project, or defining the method of a missing doit, and the tools looking at the whole baseline"

	| menu |
	menu := self newMenu.
	aFinding ifNil: [ ^ menu ].
	menu addGroup: [ :group |
		group addItem: [ :item |
			item
				name: 'Explain';
				action: [ self explainFinding: aFinding ] ] ].
	menu addGroup: [ :group |
		aFinding fixes do: [ :each |
			group addItem: [ :item |
				item
					name: each description;
					action: [ self previewAndApply: each ] ] ] ].
	menu addGroup: [ :group |
		(self otherActionsFor: aFinding) do: [ :each |
			group addItem: [ :item |
				item
					name: each key;
					action: each value ] ] ].
	self addBaselineToolsGroupTo: menu.
	^ menu
]

{ #category : 'accessing - presenters' }
StBaselinerPresenter >> findingTable [

	^ findingTable
]

{ #category : 'private - findings' }
StBaselinerPresenter >> findingsAbout: aName [
	"The findings listed whose subject is the element aName"

	^ self shownFindings select: [ :each | each subject = aName ]
]

{ #category : 'private - findings' }
StBaselinerPresenter >> fixIconOf: aFinding [
	"An icon telling that the context menu of aFinding can solve it, nil when it cannot"

	(self hasFix: aFinding) ifFalse: [ ^ nil ].
	^ self iconNamed: #repair
]

{ #category : 'actions' }
StBaselinerPresenter >> flushMarks [
	"Forget the findings of my baseline marked as wrong or not relevant, and validate again: they are all reported"

	BslWrongFindings unmarkAllOf: self model baselineClassName.
	self class irrelevantUnloadedPackages removeKey: self model baselineClassName ifAbsent: [ ].
	self validateBaseline
]

{ #category : 'accessing' }
StBaselinerPresenter >> flushMarksButton [

	^ flushMarksButton
]

{ #category : 'private - findings' }
StBaselinerPresenter >> hasFix: aFinding [
	"Whether the menu of aFinding offers something to solve it: a fix, an action on the clone of its project, or defining a missing method"

	^ aFinding fixes isNotEmpty or: [ (self otherActionsFor: aFinding) isNotEmpty ]
]

{ #category : 'private - tree' }
StBaselinerPresenter >> iconOf: anItem [

	anItem isString ifTrue: [ ^ self iconNamed: #group ].
	((self isDependency: anItem) or: [ anItem isProjectReferenceSpec ]) ifTrue: [ ^ self iconNamed: #configuration ].
	anItem isPackageSpec ifTrue: [ ^ self iconNamed: #package ].
	^ self iconNamed: #references
]

{ #category : 'private - findings' }
StBaselinerPresenter >> iconOfFinding: aFinding [

	aFinding isError ifTrue: [ ^ self iconNamed: #smallError ].
	aFinding isWarning ifTrue: [ ^ self iconNamed: #smallWarning ].
	^ self iconNamed: #smallInfo
]

{ #category : 'private - browsing' }
StBaselinerPresenter >> imageBaselineClass [
	"The class of the image named like my baseline, to browse it; nil when the image has none, for a baseline read from a file and not loaded"

	^ self baselineClassNamed: self model baselineClassName
]

{ #category : 'initialization' }
StBaselinerPresenter >> initializePresenters [

	self initializeToolbar.
	profileList := self newDropList
		               display: [ :each | each name ];
		               help: 'The platform whose packages, groups and projects the tree shows';
		               yourself.
	codeOrganizer := self packageOrganizer.
	profileWarningLabel := self newLabel.
	dependentsCheckBox := self newCheckBox
		                      label: 'Dependents';
		                      help:
			                      'Show under each project the projects its own baseline declares, read from the BaselineOf classes loaded in this image, transitively. They are shaded: they cannot be edited here';
		                      yourself.
	unusedOnDiskCheckBox := self newCheckBox
		                      label: 'Unused on disk';
		                      state: false;
		                      help: 'Report the packages of the repository that the baseline declares under no profile: Metacello never loads them';
		                      yourself.
	baselineLabel := self newLabel.
	elementTree := self newElementTree.
	filterInput := self newSearchInput
		               placeholder: 'Filter elements';
		               help: 'Show only the packages, groups and projects whose name contains this text';
		               yourself.
	requirerList := self newRequirerList.
	"The sources shown are methods of a BaselineOf class: styled as such, their pattern and their arguments are known"
	sourceCode := self newCode
		              beForBehavior: BaselineOf;
		              beNotEditable;
		              yourself.
	summaryLabel := self newLabel.
	allCheckBox := self newCheckBox
		               label: 'All';
		               state: true;
		               help: 'List the findings of every element; unchecked, only those of the element selected in the tree';
		               yourself.
	flushMarksButton := self newButton
		                    label: 'Flush marks';
		                    help: 'Forget the marks "wrong" and "not relevant" of this baseline, kept in the image across openings: its findings are all reported again';
		                    action: [ self flushMarks ];
		                    enabled: false;
		                    yourself.
	findingTable := self newFindingTable.
	findingTable contextMenu: [ self findingMenuFor: findingTable selectedItem ]
]

{ #category : 'initialization' }
StBaselinerPresenter >> initializeToolbar [
	"Undo has its own toolbar, laid out just after the Vs Image check box (defaultLayout), apart from the buttons reading a baseline. Refresh is the rightmost button"

	undoButton := self newToolbarButton
		              label: 'Undo';
		              icon: (self iconNamed: #smallUndo);
		              help: 'Take back the last change of the baseline, in the baseline class too';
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
			            label: 'Validate';
			            icon: (self iconNamed: #smallOk);
			            help: 'Check the baseline under the selected profile; under the profile of this image, also against the code of its packages loaded in the image (missing, indirect and unused requires).
It already runs on its own when:
- a baseline is opened or replaced,
- you choose another profile,
- a fix or Undo changes the baseline,
- you press Refresh,
- you tick or untick "Unused on disk".
Press it to check the current state again';
			            action: [ self validateAndReport ];
			            yourself);
		           add: (self newToolbarButton
			            label: 'Release...';
			            icon: (self iconNamed: #publish);
			            help:
				            'Show which projects of this baseline and its dependencies need a release, and why the others cannot be released';
			            action: [ self openRelease ];
			            yourself);
		           addItemRight: (self newToolbarButton
			            label: 'Refresh';
			            icon: (self iconNamed: #smallUpdate);
			            help:
				            'Read the baseline class again, changed elsewhere maybe, and check it again';
			            action: [ self refresh ];
			            yourself);
		           yourself.
	editToolbar := self newToolbar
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

{ #category : 'private - findings' }
StBaselinerPresenter >> irrelevantUnloadedPackages [
	"The names of the packages of my baseline whose #unloadedPackage finding was marked as not relevant"

	^ self class irrelevantUnloadedPackagesOf: self model baselineClassName
]

{ #category : 'private - menus' }
StBaselinerPresenter >> isCopy: aProjectName [

	^ (self model declarationsNamed: aProjectName in: self profile) anySatisfy: [ :each | each copySource isNotNil ]
]

{ #category : 'private - findings' }
StBaselinerPresenter >> isCurrentProfile [
	"Whether the selected profile is the one of this image, whose code is loaded"

	^ self profile = BslProfile current
]

{ #category : 'private - menus' }
StBaselinerPresenter >> isDeclaredWithBaseline: aProjectName [

	^ (self model declarationsNamed: aProjectName in: self profile) anySatisfy: [ :each | each node selector = #baseline:with: ]
]

{ #category : 'private - dependents' }
StBaselinerPresenter >> isDependency: anItem [
	"Whether anItem is a project of the baseline of another project, shown when Dependents is checked"

	^ anItem class == BslDependencyNode
]

{ #category : 'private - requirers' }
StBaselinerPresenter >> isDirectRequirer: anItem [
	"Whether anItem names the element selected in the tree in its requires: (or in its members, for a group): bold in the tree"

	^ (self chainLengthOfRequirer: anItem) = 2
]

{ #category : 'private - requirers' }
StBaselinerPresenter >> isIndirectRequirer: anItem [
	"Whether anItem needs the element selected in the tree only through other elements: italic in the tree"

	^ (self chainLengthOfRequirer: anItem) ifNil: [ false ] ifNotNil: [ :length | length > 2 ]
]

{ #category : 'private - findings' }
StBaselinerPresenter >> isIrrelevant: aFinding [
	"Whether aFinding was marked as not relevant: only a package not loaded can be"

	^ aFinding kind = #unloadedPackage and: [ self irrelevantUnloadedPackages includes: aFinding subject ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> isReleasable: anItem [
	"Whether anItem is a project of my baseline, which the releaser can release"

	^ anItem isNotNil and: [ anItem isString not and: [ (self isDependency: anItem) not and: [ anItem isProjectReferenceSpec ] ] ]
]

{ #category : 'private - details' }
StBaselinerPresenter >> kindOf: aSpec [

	aSpec isProjectReferenceSpec ifTrue: [ ^ 'Project' ].
	aSpec isPackageSpec ifTrue: [ ^ 'Package' ].
	^ 'Group'
]

{ #category : 'private - tree' }
StBaselinerPresenter >> labelOf: anItem [
	"Its name; for a project, followed by the version or branch its repository names, to spot it at once, and by why its dependencies cannot be shown (its baseline is not loaded in the image; when Dependents is checked, also a cycle or an unreadable baseline)"

	| spec |
	anItem isString ifTrue: [ ^ anItem capitalized ].
	spec := (self isDependency: anItem)
		        ifTrue: [ anItem spec ]
		        ifFalse: [ anItem ].
	^ String streamContents: [ :stream |
		  stream nextPutAll: anItem name.
		  spec isProjectReferenceSpec ifTrue: [
			  (self versionOf: spec) ifNotNil: [ :pinned |
				  stream
					  nextPutAll: ' (';
					  nextPutAll: pinned;
					  nextPut: $) ] ].
		  (self stateDescriptionOf: anItem) ifNotNil: [ :description |
			  stream
				  nextPutAll: ' [';
				  nextPutAll: description;
				  nextPut: $] ] ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> linkedSpecsOf: aSpec [
	"The projects of the tree loading the same baseline class as aSpec (its className), aSpec included, without the copies (project:copyFrom:with:), which have the repository of their source: the declarations an action on the project of aSpec changes together"

	| className specs |
	className := aSpec referencedSpec className.
	specs := className
		         ifNil: [ { aSpec } ]
		         ifNotNil: [ (self elementsIn: #projects) select: [ :each | each referencedSpec className = className ] ].
	specs ifEmpty: [ specs := { aSpec } ].
	^ specs reject: [ :each | self isCopy: each name ]
]

{ #category : 'private - findings' }
StBaselinerPresenter >> listedFindings [
	"The findings the table lists: those of the profile shown (shownFindings), all of them when All is checked, otherwise only those about the element selected in the tree"

	| name |
	allCheckBox state ifTrue: [ ^ self shownFindings ].
	name := self selectedElementName ifNil: [ ^ #(  ) ].
	^ self findingsAbout: name
]

{ #category : 'private - menus' }
StBaselinerPresenter >> loadedPackageOf: anItem [
	"The package of the image that anItem declares; nil for a category, a group, a project, or a package not loaded"

	anItem isSymbol ifTrue: [ ^ nil ].
	anItem isPackageSpec ifFalse: [ ^ nil ].
	(self packageOrganizer hasPackage: anItem name) ifFalse: [ ^ nil ].
	^ self packageOrganizer packageNamed: anItem name
]

{ #category : 'actions' }
StBaselinerPresenter >> markAsIrrelevant: aFinding [
	"Stop listing aFinding, a package not loaded, for my baseline"

	self irrelevantUnloadedPackages add: aFinding subject.
	self showFindings
]

{ #category : 'actions' }
StBaselinerPresenter >> markAsWrong: aFinding [
	"Record aFinding as wrong for my baseline (BslWrongFindings), and validate again: the validator leaves it out from now on, here and in the release"

	BslWrongFindings mark: aFinding of: self model baselineClassName.
	self validateBaseline
]

{ #category : 'private - findings' }
StBaselinerPresenter >> markedCount [
	"How many findings of my baseline are hidden by a mark, wrong or not relevant"

	^ (BslWrongFindings markedCountOf: self model baselineClassName) + self irrelevantUnloadedPackages size
]

{ #category : 'private - tree' }
StBaselinerPresenter >> matchesFilter: aSpec [
	"Whether the name of aSpec contains the text of the filter, ignoring case; every spec matches an empty filter"

	| pattern |
	pattern := filterInput text trimBoth.
	^ pattern isEmpty or: [ aSpec name includesSubstring: pattern caseSensitive: false ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> menuFor: anItem [
	"A menu with the actions on anItem, an element of the tree; editing the baseline of a project in another Baseliner; browsing the baseline class when the image has it; for a project, also opening its releaser"

	| menu |
	menu := self newMenu.
	anItem ifNil: [ ^ menu ].
	menu addGroup: [ :group |
		(self actionsFor: anItem) do: [ :each |
			group addItem: [ :item |
				item
					name: each key;
					action: [ self previewAndApply: each value value ] ] ] ].
	self addEditBaselineGroupTo: menu for: anItem.
	self addBrowseGroupTo: menu for: anItem.
	self addIcebergGroupTo: menu for: anItem.
	self addReleaserGroupTo: menu for: anItem.
	^ menu
]

{ #category : 'private - menus' }
StBaselinerPresenter >> methodTemplateFor: aDoItRemoval [
	"The source of a new method for the doit of aDoItRemoval: its selector, the arguments Metacello passes (the loader, the package spec) named, and a comment saying when it runs"

	| selector names |
	selector := aDoItRemoval doIt.
	names := #( 'loader' 'packageSpec' ).
	^ String streamContents: [ :stream |
		  selector numArgs = 0
			  ifTrue: [ stream nextPutAll: selector ]
			  ifFalse: [
				  selector keywords doWithIndex: [ :keyword :index |
					  index > 1 ifTrue: [ stream space ].
					  stream
						  nextPutAll: keyword;
						  space;
						  nextPutAll: (names at: index ifAbsent: [ 'argument' , index printString ]) ] ].
		  stream
			  cr;
			  tab;
			  nextPutAll: ('"Run by Metacello {1} loading ''{2}''"' format: {
				   (aDoItRemoval moment = 'pre'
					    ifTrue: [ 'before' ]
					    ifFalse: [ 'after' ]).
				   aDoItRemoval element });
			  cr;
			  cr;
			  tab ]
]

{ #category : 'private - showing' }
StBaselinerPresenter >> modelChanged [
	"Show the profiles of the new document, the current Pharo first selected, and validate it"

	self model ifNil: [ ^ self ].
	baselineLabel label: self model baselineClassName.
	profileList items: self model profiles.
	profileList selectItem: ((self model profiles includes: BslProfile current)
		 ifTrue: [ BslProfile current ]
		 ifFalse: [ self model profiles first ]).
	self validateBaseline.
	self updateButtons
]

{ #category : 'initialization' }
StBaselinerPresenter >> newElementTree [
	"The packages, groups and projects of the baseline by category. The elements needing the selected one come first, in bold when they name it, in italic when they need it through others"

	^ self newTree
		  display: [ :each | self labelOf: each ];
		  displayIcon: [ :each | self iconOf: each ];
		  displayBackgroundColor: [ :each | self backgroundColorOf: each ];
		  displayBold: [ :each | self isDirectRequirer: each ];
		  displayItalic: [ :each | self isIndirectRequirer: each ];
		  children: [ :each | self childrenOf: each ];
		  contextMenu: [ self elementMenu ];
		  help: self elementTreeHelp;
		  yourself
]

{ #category : 'initialization' }
StBaselinerPresenter >> newFindingTable [
	"The findings, one per row: severity, whether its menu offers a fix, kind, subject, profiles, and the text, which gets the remaining width"

	^ self newEasyColumnView
		  addColumn: (SpImageTableColumn new
			   width: 24;
			   evaluated: [ :each | self iconOfFinding: each ];
			   yourself);
		  addColumn: ((SpImageTableColumn title: 'Fix' evaluated: [ :each | self fixIconOf: each ])
			   width: 30;
			   yourself);
		  addColumn: ((SpStringTableColumn title: 'Kind' evaluated: [ :each | each kind ])
			   width: 160;
			   yourself);
		  addColumn: ((SpStringTableColumn title: 'Subject' evaluated: [ :each | each subject ])
			   width: 160;
			   yourself);
		  addColumn: ((SpStringTableColumn title: 'Profiles' evaluated: [ :each | self profileNamesOf: each ])
			   width: 120;
			   yourself);
		  addColumn: (SpStringTableColumn title: 'Finding' evaluated: [ :each | each text ]);
		  yourself
]

{ #category : 'initialization' }
StBaselinerPresenter >> newRequirerList [
	"The packages and groups needing the element selected in the tree, each with the chain leading to it"

	^ self newList
		  display: [ :chain | self requirerChainText: chain ];
		  displayIcon: [ :chain | (self elementNamed: chain first) ifNotNil: [ :spec | self iconOf: spec ] ];
		  help:
			  'The packages and groups needing the element selected in the tree. Select one to see its declaration, double-click it to select it in the tree';
		  contextMenu: [ self requirerMenu ];
		  yourself
]

{ #category : 'private - dependents' }
StBaselinerPresenter >> nodeOf: anItem [
	"The dependency node of anItem when Dependents is checked and it is a project, nil otherwise"

	(self isDependency: anItem) ifTrue: [ ^ anItem ].
	(self showsDependents and: [ anItem isString not and: [ anItem isProjectReferenceSpec ] ]) ifFalse: [ ^ nil ].
	^ self dependencyNodeOf: anItem
]

{ #category : 'private - menus' }
StBaselinerPresenter >> openDeclarationActionsFor: aFinding [
	"For a missing requirement, analysing the dependencies of the package aFinding is about, when it is loaded. For another requirement problem, opening the baseline on the method declaring the package; none when the image has no baseline class or no such method"

	| aClass selector |
	aFinding kind = #missingRequirement ifTrue: [
		(self packageOrganizer hasPackage: aFinding subject) ifFalse: [ ^ #(  ) ].
		^ { (('Analyse the dependencies of ''{1}''' format: { aFinding subject })
		   -> [ (StPackageAnalyzerPresenter onPackagesNamed: { aFinding subject }) open ]) } ].
	(#( #unusedRequirement #indirectRequirement ) includes: aFinding kind) ifFalse: [ ^ #(  ) ].
	aClass := self imageBaselineClass ifNil: [ ^ #(  ) ].
	selector := (self model declarationsNamed: aFinding subject in: self profile)
		            ifEmpty: [ ^ #(  ) ]
		            ifNotEmpty: [ :declarations | declarations first location selector ].
	(aClass includesSelector: selector) ifFalse: [ ^ #(  ) ].
	^ { (('Browse baseline of ''{1}''' format: { aFinding subject }) -> [ (aClass >> selector) browse ]) }
]

{ #category : 'private - menus' }
StBaselinerPresenter >> openDependencyAnalyser [
	"Open the Dependency Analyser on the packages of the baseline loaded in the image"

	| names |
	names := self baselinePackageNamesInImage.
	names ifEmpty: [ ^ self inform: 'No package of the baseline is loaded in the image' ].
	^ (StPackageAnalyzerPresenter onPackagesNamed: names) open
]

{ #category : 'actions' }
StBaselinerPresenter >> openFromImage [
	"Ask for a BaselineOf class of the image and show it"

	(self class chooseBaselineClassFrom: self) ifNotNil: [ :baselineClass | self model: (BslBaselineDocument onClass: baselineClass) ]
]

{ #category : 'actions' }
StBaselinerPresenter >> openIcebergOn: anItem [
	"Open the main window of Iceberg, the list of its repositories, with the clone of the project anItem selected when there is one"

	| browser repository list spec |
	browser := IceTipRepositoriesBrowser new.
	browser open.
	spec := (self isDependency: anItem)
		        ifTrue: [ anItem spec ]
		        ifFalse: [ anItem ].
	repository := spec ifNotNil: [
		              (self repositoryDescriptionOf: spec) ifNotNil: [ :description |
			              self repositoryAccess icebergRepositoryOf: description projectUrl ] ].
	repository ifNil: [ ^ browser ].
	list := browser projectsPanelRepositoryList.
	list items detect: [ :each | each entity = repository ] ifFound: [ :each | list selectItem: each ].
	^ browser
]

{ #category : 'actions' }
StBaselinerPresenter >> openMethodTemplate: aString in: aClass [
	"Open the system browser (Calypso) on aClass, on its tab for a new method with aString as source, not compiled yet: the user completes it and accepts it"

	| browser |
	browser := ClyFullBrowserMorph openOnClass: aClass.
	browser tabManager tools detect: [ :each | each class == ClyMethodCreationToolMorph ] ifFound: [ :tool |
		tool selectAsMainTab.
		self show: aString in: tool tries: 10 ].
	^ browser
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
	"Open the release window of the baseline shown, whose repositories are read through aRepositoryAccess. Answer its presenter"

	^ self openReleaseOn: (BslReleaseTree on: self model access: aRepositoryAccess)
]

{ #category : 'private - menus' }
StBaselinerPresenter >> otherActionsFor: aFinding [
	"Associations from a label to a block: what the menu of aFinding offers besides its fixes"

	^ (self cloneActionsFor: aFinding) , (self defineMethodActionsFor: aFinding) , (self openDeclarationActionsFor: aFinding)
	  , (self browseUserActionsFor: aFinding) , (self relevanceActionsFor: aFinding)
]

{ #category : 'private - menus' }
StBaselinerPresenter >> ownActionsForCategory: aCategory [
	"The actions adding an element to aCategory; for the projects, also removing the source directories of their repositories"

	aCategory = #packages ifTrue: [
		^ { ('Add a package...' -> [ (self request: 'Name of the new package') ifNotNil: [ :name | BslAddPackage name: name ] ]) } ].
	aCategory = #groups ifTrue: [
		^ { ('Add a group...' -> [ (self request: 'Name of the new group') ifNotNil: [ :name | BslAddGroup name: name members: #(  ) ] ]) } ].
	^ {
		  ('Add a project...' -> [
			   (self request: 'Name of the project (its baseline is BaselineOf<name>)') ifNotNil: [ :name |
				   (self request: 'Repository of the project, with a version, e.g. github://owner/repository:v1.0.0/src') ifNotNil: [
					   :repository | BslAddProject name: name repository: repository ] ] ]).
		  ('Remove the source directory from the GitHub and GitLab repositories' -> [ BslRemoveRepositoryPaths new ]) }
]

{ #category : 'private - menus' }
StBaselinerPresenter >> pharoVersionsToKeep [
	"The Pharo versions the baseline mentions that cleaning can keep: all but the oldest, since keeping it removes nothing"

	^ (BslRemovePharoVersions versionsIn: self model) allButFirst
]

{ #category : 'private - menus' }
StBaselinerPresenter >> pinActionsFor: aFinding [
	"Associations from a label to a block changing the baseline: pinning the project aFinding is about to one of the tags of its clone. None when this machine has no clone"

	| project url |
	url := (self projectUrlOfFinding: aFinding) ifNil: [ ^ #(  ) ].
	(self repositoryAccess isCloned: url) ifFalse: [ ^ #(  ) ].
	project := self projectOfFinding: aFinding.
	^ { (('Pin {1} to a recent version...' format: { project name })
	   -> [ self previewAndApply: (self changeTagTransformationFor: project) ]) }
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

{ #category : 'private - findings' }
StBaselinerPresenter >> profileNamesOf: aFinding [

	^ ', ' join: (aFinding profiles collect: [ :each | each name ])
]

{ #category : 'accessing - presenters' }
StBaselinerPresenter >> profileWarningLabel [

	^ profileWarningLabel
]

{ #category : 'private - findings' }
StBaselinerPresenter >> projectOfFinding: aFinding [
	"The project of the shown profile that aFinding is about, nil when it is about another element"

	^ (self elementsIn: #projects) detect: [ :each | each name = aFinding subject ] ifNone: [ nil ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> projectUrlOfFinding: aFinding [
	"The URL of the repository (type://owner/project) of the project aFinding is about; nil when it is about another element or a project without such a repository"

	^ (self projectOfFinding: aFinding) ifNotNil: [ :project |
		  (self repositoryDescriptionOf: project) ifNotNil: [ :description | description projectUrl ] ]
]

{ #category : 'private - findings' }
StBaselinerPresenter >> rankOf: aFinding [

	aFinding isError ifTrue: [ ^ 1 ].
	aFinding isWarning ifTrue: [ ^ 2 ].
	^ 3
]

{ #category : 'actions' }
StBaselinerPresenter >> refresh [
	"Read the baseline class again, changed elsewhere maybe (a browser, a load), and check it again; the changes made here are already in the class. A baseline given as text is only checked again"

	self model ifNil: [ ^ self ].
	self model origin canSave ifFalse: [ ^ self modelChanged ].
	self model: (BslBaselineDocument onClass: self model origin baselineClass)
]

{ #category : 'private - tree' }
StBaselinerPresenter >> refreshTree [
	"Show the tree again, after the filter changed; the element selected stays selected when it is still shown. Its path may no longer lead anywhere, the filter having already changed the children of the tree"

	| selectedName |
	selectedName := [ elementTree selectedItem ifNotNil: [ :item | item isString ifFalse: [ item name ] ] ]
		                on: SubscriptOutOfBounds
		                do: [ nil ].
	elementTree roots: self categories.
	self expandTree.
	self selectElementNamed: selectedName
]

{ #category : 'private - release' }
StBaselinerPresenter >> releaseTreeOf: aProjectSpec [
	"The release tree of the project aProjectSpec: on its baseline at the head of its clone, as a release reads and commits it; else on its BaselineOf class loaded in the image. Nil when neither is found"

	| className |
	className := self baselineClassNameOf: aProjectSpec.
	(self repositoryDescriptionOf: aProjectSpec) ifNotNil: [ :description |
		([ self repositoryAccess baselineDocumentNamed: (className allButFirst: 'BaselineOf' size) of: description projectUrl ]
			 on: NotFound
			 do: [ nil ]) ifNotNil: [ :document |
			^ BslReleaseTree on: document projectUrl: description projectUrl access: self repositoryAccess ] ].
	^ (self class environment classNamed: className) ifNotNil: [ :baselineClass |
		  BslReleaseTree on: (BslBaselineDocument onClass: baselineClass) access: self repositoryAccess ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> relevanceActionsFor: aFinding [
	"Ignoring aFinding, when it is an unused requirement the code analysis cannot see used, or a requirement cycle the user accepts; marking it as not relevant, when it is about a package not loaded (not the info saying no package is)"

	(self class ignorableKinds includes: aFinding kind) ifTrue: [ ^ { ('Ignore alert' -> [ self markAsWrong: aFinding ]) } ].
	(aFinding kind = #unloadedPackage and: [ aFinding subject ~= self model baselineClassName ]) ifFalse: [ ^ #(  ) ].
	^ { ('Mark as not relevant' -> [ self markAsIrrelevant: aFinding ]) }
]

{ #category : 'private - menus' }
StBaselinerPresenter >> removePathTransformationOf: aSpec [
	"Removing the source folder of the repository of aSpec, nil when it names none on GitHub or GitLab"

	^ (self repositoryOf: aSpec) ifNotNil: [ :repository |
		  (BslRemoveRepositoryPath pathOf: repository) ifNotNil: [ BslRemoveRepositoryPath project: aSpec name repository: repository ] ]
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

{ #category : 'private - menus' }
StBaselinerPresenter >> repositoryActionsFor: aFinding [
	"Associations from a label to a block acting on the clone of the project aFinding is about, without changing the baseline: cloning its repository when this machine has no clone, otherwise updating it"

	| project url |
	url := (self projectUrlOfFinding: aFinding) ifNil: [ ^ #(  ) ].
	project := self projectOfFinding: aFinding.
	(self repositoryAccess isCloned: url) ifFalse: [ ^ { (('Clone {1}' format: { url }) -> [ self cloneRepositoryOf: project ]) } ].
	^ { (('Update the clone of {1}' format: { url }) -> [ self updateCloneOf: project ]) }
]

{ #category : 'private - release' }
StBaselinerPresenter >> repositoryDescriptionOf: aProjectSpec [
	"The repository aProjectSpec declares, as a BslRepositoryDescription; nil when it declares none, or one not written type://owner/project"

	^ aProjectSpec referencedSpec repositoryDescriptions
		  ifEmpty: [ nil ]
		  ifNotEmpty: [ :descriptions | BslRepositoryDescription fromString: descriptions first ]
]

{ #category : 'private - menus' }
StBaselinerPresenter >> repositoryOf: aSpec [

	^ aSpec referencedSpec repositoryDescriptions ifEmpty: [ nil ] ifNotEmpty: [ :descriptions | descriptions first ]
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

{ #category : 'private - menus' }
StBaselinerPresenter >> requiredPackageOf: aFinding [
	"The package an unused requirement finding names as required, read from its removal fix; nil when it has none"

	^ aFinding fixes detect: [ :each | each isKindOf: BslRemoveRequirement ] ifFound: [ :fix | fix member ] ifNone: [ nil ]
]

{ #category : 'private - requirers' }
StBaselinerPresenter >> requirementGraph [
	"The requirements between the elements of the profile shown, nil when Metacello cannot read the baseline there. Kept until the profile or the document changes"

	version ifNil: [ ^ nil ].
	^ requirementGraph ifNil: [ requirementGraph := BslRequirementGraph onVersion: version ]
]

{ #category : 'private - requirers' }
StBaselinerPresenter >> requirerChainText: aChain [
	"One line for aChain, from an element to the one it needs: the element and how it names it when it does directly, the elements it goes through otherwise"

	aChain size = 2 ifTrue: [
		^ '{1} ({2} it)' format: {
			  aChain first.
			  ((self requirementGraph isGroup: aChain first)
				   ifTrue: [ 'includes' ]
				   ifFalse: [ 'requires' ]) } ].
	^ ' → ' join: aChain allButLast
]

{ #category : 'private - requirers' }
StBaselinerPresenter >> requirerChainsOf: aName [
	"The chains from each element needing the element aName to it, the groups included"

	^ self requirementGraph ifNil: [ #(  ) ] ifNotNil: [ :graph | (graph requirerChainsOf: aName) , (graph groupChainsOf: aName) ]
]

{ #category : 'private - requirers' }
StBaselinerPresenter >> requirerChainsOfSelection [
	"The chains from each element needing the element selected in the tree to it, the groups included"

	| name |
	name := self selectedElementName ifNil: [ ^ #(  ) ].
	(self isDependency: elementTree selectedItem) ifTrue: [ ^ #(  ) ].
	^ self requirerChainsOf: name
]

{ #category : 'private - requirers' }
StBaselinerPresenter >> requirerLengths [
	"From the name of each element needing the element selected in the tree to the length of its chain to it"

	| item |
	item := elementTree selectedItem.
	(item isNil or: [ item isString or: [ self isDependency: item ] ]) ifTrue: [ ^ Dictionary new ].
	^ self requirerLengthsOf: item name
]

{ #category : 'private - requirers' }
StBaselinerPresenter >> requirerLengthsOf: aName [
	"From the name of each element needing the element aName to the length of its chain to it (2 when it names it), computed once per element and profile: every row of the tree asks it"

	requirerLengths ifNil: [ requirerLengths := Dictionary new ].
	^ requirerLengths at: aName ifAbsentPut: [
		  (self requirerChainsOf: aName) inject: Dictionary new into: [ :lengths :each |
			  lengths at: each first put: each size.
			  lengths ] ]
]

{ #category : 'accessing' }
StBaselinerPresenter >> requirerList [

	^ requirerList
]

{ #category : 'private - menus' }
StBaselinerPresenter >> requirerMenu [
	"The menu of the element selected in the list of requirers: the one it has in the tree"

	^ self menuFor: (requirerList selectedItem ifNotNil: [ :chain | self elementNamed: chain first ])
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

{ #category : 'private - browsing' }
StBaselinerPresenter >> selectedDeclarationSelector [
	"The selector of the method declaring the selected element under the shown profile; nil for a category, a dependency or an element without declaration"

	^ self declarationSelectorOf: elementTree selectedItem
]

{ #category : 'private - findings' }
StBaselinerPresenter >> selectedElementName [
	"The name of the package, group, project or dependency selected in the tree; nil when none is, or when a category is"

	| item |
	item := elementTree selectedItem.
	(item isNil or: [ item isString ]) ifTrue: [ ^ nil ].
	^ item name
]

{ #category : 'private - menus' }
StBaselinerPresenter >> show: aString in: aTextTool tries: anInteger [
	"Put aString in the editor of aTextTool, unaccepted. The tool builds its editor once it is displayed, so wait for the next cycles of the world, anInteger at most"

	aTextTool textMorph ifNotNil: [ ^ aTextTool pendingText: aString asText ].
	anInteger > 0 ifTrue: [ self currentWorld defer: [ self show: aString in: aTextTool tries: anInteger - 1 ] ]
]

{ #category : 'private' }
StBaselinerPresenter >> showDeclarationOf: aName [
	"Show the first declaration of the element aName in the profile shown, selected in its method"

	(self model declarationsNamed: aName in: self profile) ifNotEmpty: [ :declarations |
		self showLocation: declarations first location ]
]

{ #category : 'private - showing' }
StBaselinerPresenter >> showElement: anItem [
	"Show the declaration of anItem, a spec or a dependency, and the elements needing it; without All, list only its findings"

	allCheckBox state ifFalse: [ self showFindings ].
	requirerList items: self requirerChainsOfSelection.
	(anItem isNil or: [ anItem isString ]) ifTrue: [ ^ self ].
	(self isDependency: anItem) ifTrue: [ ^ sourceCode text: '' ].
	(self model declarationsNamed: anItem name in: self profile) ifNotEmpty: [ :declarations |
		self showLocation: declarations first location ]
]

{ #category : 'private - showing' }
StBaselinerPresenter >> showFinding: aFinding [

	aFinding location ifNotNil: [ :location | self showLocation: location ]
]

{ #category : 'private - findings' }
StBaselinerPresenter >> showFindings [
	"List the findings of the last report to show (listedFindings), and count them in the summary line, and the findings hidden by a mark on the Flush marks button. Does not validate again"

	report ifNil: [ ^ self ].
	findingTable items: self listedFindings.
	summaryLabel label: (self summaryAtLevel: self validationLevel).
	self updateFlushMarksButton
]

{ #category : 'private - showing' }
StBaselinerPresenter >> showLocation: aSourceLocation [
	"Show the method of aSourceLocation, the code it covers selected"

	sourceCode text: (self model sourceOf: aSourceLocation selector).
	sourceCode selectionInterval: aSourceLocation interval
]

{ #category : 'private - showing' }
StBaselinerPresenter >> showProfile: aProfile [
	"Show the packages, groups and projects of the baseline under aProfile (and when Dependents is checked, the projects of their baselines, all opened), and the findings concerning it; no element when Metacello cannot read it there (the findings say why). The element selected before stays selected when it is still there, otherwise the default one is (selectElementNamed:)"

	| selectedName |
	selectedName := elementTree selectedItem ifNotNil: [ :item | item isString ifFalse: [ item name ] ].
	version := aProfile ifNotNil: [
		           [ self model versionFor: aProfile ]
			           on: Error
			           do: [ nil ] ].
	requirementGraph := nil.
	requirerLengths := nil.
	dependencyNodes := nil.
	elementTree roots: self categories.
	self expandTree.
	self selectElementNamed: selectedName.
	self showFindings
]

{ #category : 'private' }
StBaselinerPresenter >> showRequirersOfSelection [
	"Draw the rows of the tree again: the elements needing the element selected are in bold when they name it, in italic when they need it through others. The tooltip of the tree says which"

	| help |
	elementTree refresh.
	help := self elementTreeHelpOf: self requirerChainsOfSelection.
	elementTree help: help.
	elementTree adapter ifNotNil: [ :treeAdapter | treeAdapter setBalloonText: help ]
]

{ #category : 'private - findings' }
StBaselinerPresenter >> shownFindings [
	"The findings of the last report concerning the profile shown in the tree (found under it, or under no profile), errors first; but those marked as not relevant"

	| profile |
	profile := self profile.
	^ (report findings select: [ :each |
		   (profile isNil or: [ each profiles isEmpty or: [ each profiles includes: profile ] ]) and: [ (self isIrrelevant: each) not ] ])
		  sorted: [ :a :b | (self rankOf: a) <= (self rankOf: b) ]
]

{ #category : 'private - dependents' }
StBaselinerPresenter >> showsDependents [

	^ dependentsCheckBox state
]

{ #category : 'accessing - presenters' }
StBaselinerPresenter >> sourceCode [

	^ sourceCode
]

{ #category : 'private - tree' }
StBaselinerPresenter >> stateDescriptionOf: anItem [
	"Why the dependencies of the project anItem cannot be shown, nil when they can or anItem is not a project. Without Dependents, only a baseline not loaded in the image is said: the other states need to read the baselines"

	(self nodeOf: anItem) ifNotNil: [ :node | ^ node stateDescription ].
	(anItem isString or: [ anItem isProjectReferenceSpec not ]) ifTrue: [ ^ nil ].
	(self baselineClassOfProject: anItem) ifNotNil: [ ^ nil ].
	^ (BslDependencyNode named: anItem name environment: self baselineEnvironment profile: self profile) stateDescription
]

{ #category : 'private - findings' }
StBaselinerPresenter >> summaryAtLevel: aLevel [
	"One line counting the findings shown by severity, and saying what was checked"

	| levelText findings |
	levelText := aLevel = 1
		             ifTrue: [ '(level 1)' ]
		             ifFalse: [ '(level 2: the baseline and the code)' ].
	findings := findingTable items.
	findings isEmpty ifTrue: [ ^ 'No finding {1}' format: { levelText } ].
	^ '{1}, {2}, {3} {4}' format: {
		  (self count: (findings count: [ :each | each isError ]) of: 'error').
		  (self count: (findings count: [ :each | each isWarning ]) of: 'warning').
		  (self count: (findings count: [ :each | each isError not and: [ each isWarning not ] ]) of: 'info').
		  levelText }
]

{ #category : 'accessing - presenters' }
StBaselinerPresenter >> summaryLabel [

	^ summaryLabel
]

{ #category : 'accessing - presenters' }
StBaselinerPresenter >> toolbar [

	^ toolbar
]

{ #category : 'private - menus' }
StBaselinerPresenter >> transformationOnLinked: aSpec with: aBlock description: aString [
	"One transformation applying aBlock (a spec -> a transformation or nil) to every declaration linked to aSpec (linkedSpecsOf:); nil when none applies"

	^ BslCompositeTransformation
		  withAll: ((self linkedSpecsOf: aSpec) collect: aBlock thenSelect: [ :each | each isNotNil ])
		  description: aString
]

{ #category : 'actions' }
StBaselinerPresenter >> undo [
	"Take back the last change of the baseline, in the baseline class too. Say why when the class refuses it (changed elsewhere since)"

	[ self model undo ]
		on: BslCannotSave
		do: [ :error | ^ self inform: error messageText ].
	self documentChanged
]

{ #category : 'accessing - presenters' }
StBaselinerPresenter >> undoButton [

	^ undoButton
]

{ #category : 'accessing' }
StBaselinerPresenter >> unusedOnDiskCheckBox [

	^ unusedOnDiskCheckBox
]

{ #category : 'private - showing' }
StBaselinerPresenter >> updateButtons [
	"Enable undo when there is something to undo"

	undoButton enabled: self model canUndo.
	self withWindowDo: [ :window | window title: self windowTitle ]
]

{ #category : 'actions' }
StBaselinerPresenter >> updateCloneOf: aProjectSpec [
	"Bring the clone of the repository of the project aProjectSpec up to date with its remote: its branches and its tags"

	(self repositoryDescriptionOf: aProjectSpec) ifNotNil: [ :description |
		[ self repositoryAccess fetch: description projectUrl ]
			on: Error
			do: [ :error |
				self inform: ('Cannot update the clone of {1}: {2}' format: {
					 description projectUrl.
					 error messageText }) ] ]
]

{ #category : 'private - findings' }
StBaselinerPresenter >> updateFlushMarksButton [
	"Enabled only when findings of my baseline are hidden by a mark; its label counts them"

	| count |
	count := self markedCount.
	flushMarksButton
		label: (count = 0
			 ifTrue: [ 'Flush marks' ]
			 ifFalse: [ 'Flush marks (' , count printString , ')' ]);
		enabled: count > 0
]

{ #category : 'private - findings' }
StBaselinerPresenter >> updateProfileWarning [
	"Warn, beside the profile list, when the selected profile is not the one of this image: the baseline is then not compared with the code"

	profileWarningLabel label: (self isCurrentProfile
		 ifTrue: [ '' ]
		 ifFalse: [
			 'Not the profile of this image ({1}): the code is not checked under {2}. Load the baseline in that platform to check it.'
				 format: {
					 BslProfile current name.
					 self profile name } ])
]

{ #category : 'actions' }
StBaselinerPresenter >> validateAndReport [
	"The Validate button: validate the baseline under the selected profile and tell the user the outcome, even when there is no finding"

	self validateBaseline.
	report ifNil: [ ^ self ].
	self inform: ('{1}: {2} under {3}' format: {
		 self model baselineClassName.
		 summaryLabel label.
		 self profile name })
]

{ #category : 'actions' }
StBaselinerPresenter >> validateBaseline [
	"Validate the baseline under the selected profile only. Under the profile of this image, also compare it with the code of its packages loaded in the image (level 2); under another profile, the code loaded is not the one of that platform: only the baseline itself is checked (level 1), and profileWarningLabel says so"

	self profile ifNil: [ ^ self ].
	report := (BslValidator on: self model)
		          checks: self checks;
		          profiles: { self profile };
		          packageOrganizer: (self isCurrentProfile ifTrue: [ codeOrganizer ]);
		          validate.
	self updateProfileWarning.
	self showFindings
]

{ #category : 'private - findings' }
StBaselinerPresenter >> validationLevel [
	"The level of the checks run by validateBaseline: 2 under the profile of this image, against its code; 1 under another profile"

	^ (self isCurrentProfile and: [ codeOrganizer isNotNil ])
		  ifTrue: [ 2 ]
		  ifFalse: [ 1 ]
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

	^ self model
		  ifNil: [ 'Baseliner' ]
		  ifNotNil: [ :document | 'Baseliner: ' , document baselineClassName ]
]
