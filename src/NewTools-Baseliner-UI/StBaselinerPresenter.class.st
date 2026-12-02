"
I am the Baseliner: a window to read, check and change a Metacello baseline (a `BaselineOf` class of the image).

My model is a `BslBaselineDocument`. I show, for the profile chosen in the drop list (a platform the baseline mentions), its projects, packages and groups in a tree; the declaration of the selected one; and, at the bottom, the findings of `BslValidator` concerning that profile, errors first, with a summary line counting them. Beside the tree, a list shows the packages and groups needing the selected element, directly or through which others (`BslRequirementGraph`); selecting one shows its declaration, double-clicking it selects it in the tree, and its context menu is the one it has in the tree. The Refresh button, at the right of the toolbar, reads the baseline class again (changed in a browser or by a load) and checks it again, asking first when changes are not saved. In the tree, those naming it are in bold, those needing it through others in italic. ""All"", beside the summary, lists the findings of every element; unchecked, only those about the element selected in the tree. Selecting a finding selects its code in the source, and a wrench in its Fix column tells that its context menu can solve it. ""Vs Image"", above the tree, also runs the level 2 checks, which compare the baseline with the code of its packages loaded in the image. ""Release..."" opens the release window of the baseline (`StBaselinerReleasePresenter`).

## Examples

```
StBaselinerPresenter exampleWithProblems.
StBaselinerPresenter exampleBaseliner
```

## Design Rationale

- I change the baseline only through transformations (`BslTransformation`): the fixes of a finding (its context menu) and the actions on an element of the tree (its context menu, asking what they need). Each one is previewed (`StBaselinerChangesPresenter`) before it is applied, and ""Undo"" takes it back. ""Save"" shows the diff of every method changed since the document was read or saved, and compiles them into the baseline class; a baseline with errors is saved only after a warning (""Save anyway""). Once saved, the changes can no longer be undone. Until then, the tree marks the elements changed with * and a color, and the title the baseline with *: the changes stay in the window until saved. A release reads the baseline as saved, so ""Release..."" asks first whether to save them.
- The tree is computed from the version spec of the selected profile, so an element declared only for another platform is shown only under that profile. When Metacello cannot read the baseline under a profile, the tree is empty and the findings say why.
- The baseline is validated under all the profiles at once, but only the findings concerning the profile shown in the tree are listed (their Profiles column says which other profiles they concern); choosing another profile lists its findings without validating again.
- The context menu of an element browses the `BaselineOf` class of the image named like the baseline, on the method declaring the element. The context menu of a finding about a project also acts on the clone of its repository: it clones it when this machine has none, otherwise it updates it (fetch) and pins the project to one of its recent tags. The menu of a missing doit also defines the method: the system browser opens on the baseline class of the image, on a new method with the selector and its arguments, not compiled (`openMethodTemplate:in:`).
- ""Dependents"", above the tree, shows under each project the projects its own baseline declares, transitively (`BslDependencyNode`), in the style `baselinerDependency` (shaded): they cannot be edited here. My colors are styles that `StBaselinerStyleContributor` adds to the Pharo application. They are read from the `BaselineOf` classes loaded in the image (`baselineEnvironment`), never from clones or tags, under the profile shown. A project whose baseline is not loaded, cannot be read, or closes a cycle is marked so (`[not loaded]`, `[no readable baseline]`, `[cycle]`) and has no children; `[not loaded]` is shown even without Dependents, since such a project has no ""Edit baseline"" either. These projects belong to other baselines: they are shown and browsed, never changed.
- Level 2 is off by default: it reads the packages of the image, and only makes sense when the project is loaded.

## Usage

1. `StBaselinerPresenter class>>openOn:` (a document) and `StBaselinerPresenter class>>openOnClass:` (a `BaselineOf` class) open me in the Pharo application; the ""Baseline Editor"" item of the Sources menu of the world (`menuCommandOn:`, just after the Git Repositories Browser) asks for a `BaselineOf` class first (`openChoosingBaseline`). The ""Open..."" button replaces my document by one on a `BaselineOf` class chosen in a `StBrowserSearchPresenter`.
2. Each new document (`model:`) refills the profiles and validates it again, and its first project is selected (its first package when it has none); after an edit or a change of profile, the selected element stays selected while it is still there; ""Validate"" and ""Vs Image"" validate again the current one.
3. `previewAndApply:` shows a transformation and applies it when accepted; `applyTransformation:` applies it at once; both show the changed method, the new tree and the new findings. `undo` takes back the last one.
4. `saveDocument` shows the unsaved changes and saves them when accepted; the Save button is enabled when there are some and the document has an origin to save to.
5. `report` answers the `BslValidationReport` of the last validation, under all the profiles.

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
		'codeCheckBox',
		'elementTree',
		'sourceCode',
		'findingTable',
		'report',
		'version',
		'summaryLabel',
		'undoButton',
		'saveButton',
		'editToolbar',
		'repositoryAccess',
		'changedNames',
		'baselineEnvironment',
		'dependencyNodes',
		'dependentsCheckBox',
		'allCheckBox',
		'requirementGraph',
		'requirerLengths',
		'requirerList'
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
	"The actions on the project aSpec; removing the source folder of its repository only when it is on GitHub or GitLab and names one"

	| name repository actions |
	name := aSpec name.
	repository := aSpec referencedSpec repositoryDescriptions ifEmpty: [ nil ] ifNotEmpty: [ :descriptions | descriptions first ].
	actions := OrderedCollection new.
	actions add: 'Set the repository...' -> [
		(self request: 'Repository of the project, with a version' initialAnswer: (repository ifNil: [ '' ])) ifNotNil: [ :newRepository |
			BslSetProjectRepository project: name repository: newRepository ] ].
	(repository ifNotNil: [ BslRemoveRepositoryPath pathOf: repository ]) ifNotNil: [ :path |
		actions add: ('Remove the source folder ''{1}'' from the repository' format: { path })
			-> [ BslRemoveRepositoryPath project: name repository: repository ] ].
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
StBaselinerPresenter >> addBrowseGroupTo: aMenu for: anItem [
	"Browsing the baseline class of anItem, when the image has it"

	(self classToBrowseFor: anItem) ifNotNil: [ :aClass |
		aMenu addGroup: [ :group |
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
	"Change the baseline with aTransformation, then show the changed method, the new tree and the new findings"

	| changes |
	changes := aTransformation changesIn: self model.
	self model apply: aTransformation.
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
	^ self baselineClassNamed: ('BaselineOf' , anItem name) asSymbol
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
		self inform: 'No version found in the clone of ' , description projectUrl.
		^ nil ].
	^ (self chooseTagOf: aSpec among: tags current: description version) ifNotNil: [ :tag |
		  BslSetProjectRepository project: aSpec name repository: (description withVersion: tag) asString ]
]

{ #category : 'private - tree' }
StBaselinerPresenter >> changedColor [
	"The color of the style baselinerChanged; nil when my application has no such style"

	^ (self drawStyleNamed: 'baselinerChanged') ifNotNil: [ :draw | draw color ]
]

{ #category : 'accessing' }
StBaselinerPresenter >> changedNames [
	"The names of the elements changed since the baseline was read or saved, computed once per change of the document"

	^ changedNames ifNil: [ changedNames := Set new ]
]

{ #category : 'private - tree' }
StBaselinerPresenter >> childrenOf: anItem [
	"The elements of a category; when Dependents is checked, the projects declared by the baseline of a project, read from the image"

	anItem isString ifTrue: [ ^ self elementsIn: anItem ].
	^ (self nodeOf: anItem) ifNil: [ #(  ) ] ifNotNil: [ :node | node children ]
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

	profileList whenSelectedItemChangedDo: [ :each | self showProfile: each ].
	codeCheckBox whenChangedDo: [ self validateBaseline ].
	dependentsCheckBox whenChangedDo: [ self showProfile: self profile ].
	allCheckBox whenChangedDo: [ self showFindings ].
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
		(self elementsIn: category) ifNotEmpty: [ :elements | ^ self elementPathOf: elements first name ] ].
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
			   yourself)
		  expand: false;
		  add: (SpPanedLayout newTopToBottom
			   positionOfSlider: 65 percent;
			   add: (SpPanedLayout newLeftToRight
				    positionOfSlider: 30 percent;
				    add: (SpBoxLayout newTopToBottom
					     add: (SpBoxLayout newLeftToRight
						      spacing: 10;
						      add: codeCheckBox expand: false;
						      add: dependentsCheckBox expand: false;
						      yourself)
					     expand: false;
					     add: elementTree;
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
StBaselinerPresenter >> findingMenuFor: aFinding [
	"A menu with the fixes of aFinding, and the actions solving it without changing the baseline: on the clone of its project, or defining the method of a missing doit"

	| menu |
	menu := self newMenu.
	aFinding ifNil: [ ^ menu ].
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
	codeCheckBox := self newCheckBox
		                label: 'Vs Image';
		                help: 'Also compare the baseline with the code of its packages loaded in this image (level 2 checks)';
		                yourself.
	dependentsCheckBox := self newCheckBox
		                      label: 'Dependents';
		                      help:
			                      'Show under each project the projects its own baseline declares, read from the BaselineOf classes loaded in this image, transitively. They are shaded: they cannot be edited here';
		                      yourself.
	elementTree := self newElementTree.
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
	findingTable := self newFindingTable.
	findingTable contextMenu: [ self findingMenuFor: findingTable selectedItem ]
]

{ #category : 'initialization' }
StBaselinerPresenter >> initializeToolbar [
	"Save and Undo have their own toolbar, laid out just after the Vs Image check box (defaultLayout), apart from the buttons reading a baseline. Refresh is the rightmost button"

	saveButton := self newToolbarButton
		              label: 'Save';
		              icon: (self iconNamed: #smallSave);
		              help: 'Compile the changes into the baseline class. The changed elements are marked with *';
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
		           addItemRight: (self newToolbarButton
			            label: 'Refresh';
			            icon: (self iconNamed: #smallUpdate);
			            help:
				            'Read the baseline class again, changed elsewhere maybe, and check it again. Asks first when changes are not saved';
			            action: [ self refresh ];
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

	^ anItem isString not and: [ (self isDependency: anItem) not and: [ self changedNames includes: anItem name ] ]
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
	"Its name; for a project, followed by the version or branch its repository names, to spot it at once, and by why its dependencies cannot be shown (its baseline is not loaded in the image; when Dependents is checked, also a cycle or an unreadable baseline); followed by * when its declaration changed since the baseline was read or saved"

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
				  nextPut: $] ].
		  (self isChanged: anItem) ifTrue: [ stream nextPutAll: ' *' ] ]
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
StBaselinerPresenter >> newElementTree [
	"The packages, groups and projects of the baseline by category. The elements needing the selected one come first, in bold when they name it, in italic when they need it through others"

	^ self newTree
		  display: [ :each | self labelOf: each ];
		  displayIcon: [ :each | self iconOf: each ];
		  displayColor: [ :each | self colorOf: each ];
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

{ #category : 'actions' }
StBaselinerPresenter >> openFromImage [
	"Ask for a BaselineOf class of the image and show it"

	(self class chooseBaselineClassFrom: self) ifNotNil: [ :baselineClass | self model: (BslBaselineDocument onClass: baselineClass) ]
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
	"Open the release window of the baseline shown, whose repositories are read through aRepositoryAccess. A release reads the baseline as saved: with unsaved changes, ask whether to save them first. Answer its presenter, nil when the user cancels"

	^ self openReleaseOn: (BslReleaseTree on: (self documentToRelease ifNil: [ ^ nil ]) access: aRepositoryAccess)
]

{ #category : 'private - menus' }
StBaselinerPresenter >> otherActionsFor: aFinding [
	"Associations from a label to a block: what the menu of aFinding offers besides its fixes"

	^ (self cloneActionsFor: aFinding) , (self defineMethodActionsFor: aFinding)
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
	"Read the baseline again from its class, changed elsewhere maybe (a browser, a load), and check it again. Its unsaved changes would be lost: ask first. A baseline given as text is only checked again"

	self model ifNil: [ ^ self ].
	self model origin canSave ifFalse: [ ^ self modelChanged ].
	(self model hasUnsavedChanges and: [
		 (self application confirm: 'Refreshing reads the baseline class again and drops the changes not saved. Refresh anyway?') not ])
		ifTrue: [ ^ self ].
	self model: (BslBaselineDocument onClass: self model origin baselineClass)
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
	"List the findings of the last report to show (listedFindings), and count them in the summary line. Does not validate again"

	report ifNil: [ ^ self ].
	findingTable items: self listedFindings.
	summaryLabel label: (self summaryAtLevel: self validationLevel)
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
	"The findings of the last report concerning the profile shown in the tree (found under it, or under no profile), errors first"

	| profile |
	profile := self profile.
	^ (report findings select: [ :each | profile isNil or: [ each profiles isEmpty or: [ each profiles includes: profile ] ] ])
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

{ #category : 'actions' }
StBaselinerPresenter >> validateBaseline [
	"Validate the baseline under all its profiles, also against the code when asked, and show the findings of the selected profile"

	report := ((BslValidator on: self model) packageOrganizer: (codeCheckBox state ifTrue: [ self packageOrganizer ])) validate.
	self showFindings
]

{ #category : 'private - findings' }
StBaselinerPresenter >> validationLevel [
	"The level of the checks run by validateBaseline: 2 when Vs Image is checked"

	^ codeCheckBox state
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
	"Followed by * while the baseline has unsaved changes"

	^ self model ifNil: [ 'Baseliner' ] ifNotNil: [ :document |
		  String streamContents: [ :stream |
			  stream
				  nextPutAll: 'Baseliner: ';
				  nextPutAll: document baselineClassName.
			  document hasUnsavedChanges ifTrue: [ stream nextPutAll: ' *' ] ] ]
]
