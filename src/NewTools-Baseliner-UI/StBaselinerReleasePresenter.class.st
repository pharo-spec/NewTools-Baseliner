"
I am the release window of a project: for its baseline and every project it depends on, transitively, I show whether it needs a release and, when it cannot be released, why. The user chooses the projects to release (the check box of a row needing a release) and their tags. Nothing is changed until the user releases: ""Plan..."" shows the plan of the release of the projects selected (`StBaselinerReleasePlanPresenter`); ""Release..."" shows it again to be accepted, runs it (`BslReleaseRunner`), shows what was done, and reads the repositories again.

My model is a built `BslReleaseTree`. Its projects are rows of a tree table, each under the projects depending on it: icon and name, state, current `vX.Y.Z` version, number of commits after it, and details (the reason of the state, or what changed since the tag). Below, the selected project: its state, its repository as its parents pin it, who depends on it, and the subject lines of its commits after its current version (to choose its new version: is it a major?). When it is selected to be released, its new version can be typed, or chosen among three proposals (patch, minor, major); a refused version is not taken, and the reason is shown under it.

## Examples

```
StBaselinerReleasePresenter exampleRecorded.
StBaselinerReleasePresenter exampleNewToolsBaseliner
```

## Design Rationale

- I only show the tree: the states and their reasons are decided by `BslReleaseTree` (its class comment lists the checks), the texts by `BslReleaseNode` (`stateName`, `detailText`, `stateText`).
- Every project is reachable without opening a row: the rows having dependencies are opened under the parent each project was first met through. A project shared by several parents, or met again through a cycle, appears under each of them but is opened once.
- The commits are counted from the current version only: a project without one shows no count, its details say ""no version yet"".
- Building the tree fetches every repository and may clone some: it runs as a job showing that the repositories are being read (`build:`), before I open and on Refresh.

## Usage

1. `StBaselinerReleasePresenter class>>openOnClass:` opens me on a `BaselineOf` class of the image, read from its Iceberg clone; `openOn:access:` on a document read through any `BslRepositoryAccess`. The ""Release..."" button of `StBaselinerPresenter` (`openRelease`) opens me on the baseline it shows. The ""Releaser"" item of the Sources menu of the world (`menuCommandOn:`, just after the Baseline Editor) asks for a `BaselineOf` class first (`openChoosingBaseline`).
2b. The context menu of a flagged dependency (not supported, not ready, behind, with errors or read only: `isFlagged:`) also lists what the Baseliner offers on the findings about it in the baseline declaring it (`findingActionsFor:`, through a `StBaselinerPresenter` on that baseline): cloning or updating its clone happens at once; a fix or a new pin opens that Baseliner, to preview the change, which is written to its baseline class when applied and can be undone there. The tree shows the change after Refresh.
2. Refresh (`refresh`) builds my tree again, reading every repository again, and shows the new one.
3. Open... (`openFromImage`) asks for a `BaselineOf` class of the image (`StBaselinerPresenter class>>chooseBaselineClassFrom:`) and shows its release instead, its repositories read through the access of my current tree: I am also a standalone tool, not only a window of the Baseliner.

## Implementation Notes

- The release check box comes after the project name: a tree indents its first column. It is a column view column of mine, not an `SpCheckBoxTableColumn`, which cannot disable a row and registers its handlers again each time a row presenter is bound to another project.
- Selecting a project reads the tree again into new nodes (`treeChanged`): the row of the same project is selected again. In Morphic, expanding a path selects it (`SpMorphicTreeTableDataSource>>expandPath:`, a Spec bug), so the selection is cleared after the rows are expanded.

- The text columns are defined once, in `textColumns` (title, width, text of a node): the tree table is built from it and `textsOf:` answers the texts of a row from it.
"
Class {
	#name : 'StBaselinerReleasePresenter',
	#superclass : 'SpPresenterWithModel',
	#instVars : [
		'toolbar',
		'projectTree',
		'detailsText',
		'commitList',
		'commitsLabel',
		'tagInput',
		'proposalButtons',
		'refusalLabel',
		'planButton',
		'releaseButton'
	],
	#category : 'NewTools-Baseliner-UI',
	#package : 'NewTools-Baseliner-UI'
}

{ #category : 'instance creation' }
StBaselinerReleasePresenter class >> build: aReleaseTree [
	"Build aReleaseTree, showing that the repositories are being read: fetching them takes a while. Answer aReleaseTree"

	[ :job |
		job title: 'Reading the repositories of ' , aReleaseTree document baselineClassName.
		aReleaseTree build ] asJob run.
	^ aReleaseTree
]

{ #category : 'examples' }
StBaselinerReleasePresenter class >> exampleNewToolsBaseliner [
	"The release window of the Baseliner itself, read from its Iceberg clone: its repository is fetched"

	<example>
	self openOnClass: BaselineOfNewToolsBaseliner
]

{ #category : 'examples' }
StBaselinerReleasePresenter class >> exampleRecorded [
	"The release window of a tree read from recorded repositories: nothing is fetched"

	<example>
	self instanceRecorded open
]

{ #category : 'instances' }
StBaselinerReleasePresenter class >> instanceRecorded [
	"Root, up to date, depends on Clap, needing a release, which depends on Commander, up to date, and on Shapes, on GitLab, not supported"

	<sampleInstance>
	^ self newApplication: SpApplication new model: BslReleaseTree instanceRecorded
]

{ #category : 'world menu' }
StBaselinerReleasePresenter class >> menuCommandOn: aBuilder [
	"The Releaser in the Versioning group of the Sources menu, just after the Baseline Editor"

	<worldMenu>
	(aBuilder item: #Releaser)
		parent: #Versioning;
		order: 1.2;
		iconName: #publish;
		help: 'Release a project and its dependencies: create their new versions and pin their baselines to them';
		action: [ self openChoosingBaseline ]
]

{ #category : 'opening' }
StBaselinerReleasePresenter class >> openChoosingBaseline [
	"Ask for a BaselineOf class of the image and open its release window; nothing when cancelled"

	(StBaselinerPresenter chooseBaselineClassFrom: (SpPresenter newApplication: StPharoApplication current)) ifNotNil: [
		:baselineClass | self openOnClass: baselineClass ]
]

{ #category : 'instance creation' }
StBaselinerReleasePresenter class >> openOn: aDocument access: aRepositoryAccess [
	"Open the release window of the baseline aDocument, whose repositories are read through aRepositoryAccess, in the Pharo application"

	^ (self newApplication: StPharoApplication current model: (self build: (BslReleaseTree on: aDocument access: aRepositoryAccess)))
		  open
]

{ #category : 'instance creation' }
StBaselinerReleasePresenter class >> openOnClass: aBaselineClass [
	"Open the release window of the BaselineOf class aBaselineClass of the image, released from its Iceberg clone"

	^ self openOn: (BslBaselineDocument onClass: aBaselineClass) access: BslIcebergRepositoryAccess new
]

{ #category : 'private - findings' }
StBaselinerReleasePresenter >> baselinerOnParentOf: aNode [
	"A Baseliner, not opened, on the baseline declaring aNode (the one of its first parent), reading the repositories through my access; nil when that baseline cannot be read"

	^ (self model baselineDocumentOf: aNode parents first) ifNotNil: [ :document |
		  (StBaselinerPresenter newApplication: self application model: document)
			  repositoryAccess: self model access;
			  yourself ]
]

{ #category : 'actions' }
StBaselinerReleasePresenter >> browseBaselineOf: aNode [
	"Open a code browser on the BaselineOf class of the project of aNode and answer it; nil when the class is not loaded in the image"

	^ (self model baselineClassOf: aNode) ifNotNil: [ :baselineClass | Smalltalk tools browser openOnClass: baselineClass ]
]

{ #category : 'private - columns' }
StBaselinerReleasePresenter >> commitCountOf: aNode [
	"Counted from the current version only: without one, the commits are not counted"

	^ aNode currentTag ifNil: [ '' ] ifNotNil: [ aNode commits size printString ]
]

{ #category : 'accessing' }
StBaselinerReleasePresenter >> commitList [

	^ commitList
]

{ #category : 'actions' }
StBaselinerReleasePresenter >> commitRepositoryOf: aNode [
	"Open the commit window of Iceberg on the clone of aNode, to commit its changes made in the image; once it is closed, check the projects again: aNode may now be ready to release"

	(self icebergRepositoryOf: aNode) ifNotNil: [ :repository |
		(IceTipCommitBrowser onRepository: repository) open whenClosedDo: [ self refresh ] ]
]

{ #category : 'initialization' }
StBaselinerReleasePresenter >> connectPresenters [

	projectTree
		whenSelectedItemChangedDo: [ :node | self showNode: node ];
		contextMenu: [ self projectMenu ].
	tagInput whenTextChangedDo: [ :text | self tagTyped: text ].
	proposalButtons do: [ :each | each action: [ tagInput text: (each propertyAt: #tag) ] ]
]

{ #category : 'private - columns' }
StBaselinerReleasePresenter >> currentTagOf: aNode [

	^ aNode currentTag ifNil: [ '' ] ifNotNil: [ :tag | tag name ]
]

{ #category : 'layout' }
StBaselinerReleasePresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  add: toolbar expand: false;
		  add: (SpPanedLayout newTopToBottom
			   positionOfSlider: 60 percent;
			   add: projectTree;
			   add: (SpPanedLayout newLeftToRight
				    positionOfSlider: 50 percent;
				    add: (SpBoxLayout newTopToBottom
					     spacing: 5;
					     add: detailsText;
					     add: self tagLayout expand: false;
					     add: refusalLabel expand: false;
					     yourself);
				    add: (SpBoxLayout newTopToBottom
					     add: commitsLabel expand: false;
					     add: commitList;
					     yourself);
				    yourself);
			   yourself);
		  yourself
]

{ #category : 'private - showing' }
StBaselinerReleasePresenter >> descriptionOf: aNode [

	^ String streamContents: [ :stream |
		  stream
			  nextPutAll: aNode name;
			  nextPutAll: ': ';
			  nextPutAll: aNode stateText;
			  cr;
			  nextPutAll: 'Repository: ';
			  nextPutAll: (aNode repository ifNil: [ 'unknown' ] ifNotNil: [ :repository | repository asString ]).
		  aNode parents ifNotEmpty: [ :parents |
			  stream
				  cr;
				  nextPutAll: 'Depended on by: '.
			  parents do: [ :each | stream nextPutAll: each name ] separatedBy: [ stream nextPutAll: ', ' ] ] ]
]

{ #category : 'actions' }
StBaselinerReleasePresenter >> deselectForRelease: aNode [
	"Do not release aNode. The tree is read again, keeping the row selected"

	self model deselectForRelease: aNode.
	self treeChanged
]

{ #category : 'accessing' }
StBaselinerReleasePresenter >> detailsText [

	^ detailsText
]

{ #category : 'actions' }
StBaselinerReleasePresenter >> editBaselineOf: aNode [
	"Open the Baseliner on the baseline of the project of aNode and answer it; tell the user and answer nil when it cannot be found"

	^ (self model baselineDocumentOf: aNode)
		  ifNil: [
			  self inform: 'No baseline found for ' , aNode name.
			  nil ]
		  ifNotNil: [ :document |
			  (StBaselinerPresenter newApplication: self application model: document)
				  open;
				  yourself ]
]

{ #category : 'private - showing' }
StBaselinerReleasePresenter >> expandProjects [
	"Open the row of every project having dependencies, under the parent it was first met through: a shared project or a cycle is not opened again"

	self model nodes do: [ :each | each children ifNotEmpty: [ projectTree expandPath: (self pathOf: each) ] ]
]

{ #category : 'private - findings' }
StBaselinerReleasePresenter >> findingActionsFor: aNode [
	"Associations from a label to a block: for a flagged dependency, what the context menu of the findings about it in the baseline declaring it offers in the Baseliner, each label once. Acting on its clone happens at once; a change of that baseline (a fix, a new pin) opens a Baseliner on it, to preview the change, then undo or save it"

	| baseliner |
	(self isFlagged: aNode) ifFalse: [ ^ #(  ) ].
	baseliner := (self baselinerOnParentOf: aNode) ifNil: [ ^ #(  ) ].
	^ self withoutRepeatedLabels: ((baseliner findingsAbout: aNode name) flatCollect: [ :finding |
		   (baseliner repositoryActionsFor: finding)
		   ,
			   ((finding fixes collect: [ :fix | fix description -> [ baseliner previewAndApply: fix ] ])
			    , (baseliner pinActionsFor: finding) collect: [ :each |
				    each key -> [
					    baseliner open.
					    each value value ] ]) ])
]

{ #category : 'private - menus' }
StBaselinerReleasePresenter >> hasUncommittedChanges: aNode [
	"Whether the clone of aNode has changes in the image not committed yet; false when it has no clone"

	^ (self icebergRepositoryOf: aNode) ifNil: [ false ] ifNotNil: [ :repository | repository isModified ]
]

{ #category : 'private - menus' }
StBaselinerReleasePresenter >> icebergRepositoryOf: aNode [
	"The Iceberg repository of the clone of aNode, nil when there is none"

	^ self model access icebergRepositoryOf: aNode projectUrl
]

{ #category : 'private - columns' }
StBaselinerReleasePresenter >> iconOf: aNode [

	^ self iconNamed: ({
		   (#upToDate -> #smallOk).
		   (#needsRelease -> #smallNew).
		   (#notReady -> #smallWarning).
		   (#behind -> #smallUpdate).
		   (#readOnly -> #smallLock).
		   (#hasErrors -> #smallError).
		   (#notSupported -> #smallCancel) } asDictionary at: aNode state ifAbsent: [ #blank ])
]

{ #category : 'initialization' }
StBaselinerReleasePresenter >> initializePresenters [

	planButton := self newToolbarButton
		              label: 'Plan...';
		              icon: (self iconNamed: #smallLoadProject);
		              help: 'Show every version, commit and push the release of the selected projects would make, in order';
		              action: [ self showPlan ];
		              disable;
		              yourself.
	releaseButton := self newToolbarButton
		                 label: 'Release...';
		                 icon: (self iconNamed: #publish);
		                 help:
			                 'Show the plan, then, once accepted, make its versions, commits and pushes, stopping at the first that fails';
		                 action: [ self releaseSelection ];
		                 disable;
		                 yourself.
	toolbar := self newToolbar
		           add: (self newToolbarButton
			            label: 'Open...';
			            icon: (self iconNamed: #open);
			            help: 'Open the release of a baseline of the image (a BaselineOf class)';
			            action: [ self openFromImage ];
			            yourself);
		           add: planButton;
		           add: releaseButton;
		           addItemRight: (self newToolbarButton
			            label: 'Refresh';
			            icon: (self iconNamed: #smallUpdate);
			            help: 'Fetch every repository and check every project again';
			            action: [ self refresh ];
			            yourself);
		           yourself.
	projectTree := self newProjectTree.
	detailsText := self newText
		               beNotEditable;
		               yourself.
	tagInput := self newTextInput
		            placeholder: 'vX.Y.Z';
		            help: 'The version to release the selected project with: a new vX.Y.Z after its current version';
		            yourself.
	proposalButtons := (1 to: 3) collect: [ :each | self newButton ].
	refusalLabel := self newLabel.
	commitsLabel := self newLabel.
	commitList := self newEasyListView
		              display: [ :each | each ];
		              yourself
]

{ #category : 'initialization' }
StBaselinerReleasePresenter >> initializeWindow: aWindowPresenter [

	super initializeWindow: aWindowPresenter.
	aWindowPresenter
		title: self windowTitle;
		initialExtent: 950 @ 600
]

{ #category : 'private - findings' }
StBaselinerReleasePresenter >> isFlagged: aNode [
	"Whether aNode is a dependency that cannot be released as it is: not supported, not ready, behind, with errors or read only"

	^ aNode isRoot not and: [ (#( #upToDate #needsRelease ) includes: aNode state) not ]
]

{ #category : 'initialization' }
StBaselinerReleasePresenter >> modelChanged [
	"Show the projects of the new tree, every one reachable without opening a row, none selected"

	self model ifNil: [ ^ self ].
	projectTree roots: { self model root }.
	self expandProjects.
	"Workaround for a Spec bug: in Morphic, expanding a path selects it (SpMorphicTreeTableDataSource>>expandPath:)"
	projectTree unselectAll.
	self showNode: nil.
	self updateButtons.
	self withWindowDo: [ :window | window title: self windowTitle ]
]

{ #category : 'initialization' }
StBaselinerReleasePresenter >> newProjectTree [
	"One row per project, its dependencies below it: its icon and name, whether to release it, then the textColumns. The check box comes after the name: a tree indents its first column"

	| tree |
	tree := self newEasyTreeColumnView
		        addColumn: (SpCompositeTableColumn new
			         title: 'Project';
			         addColumn: ((SpImageTableColumn evaluated: [ :node | self iconOf: node ])
				          width: 20;
				          yourself);
			         addColumn: (SpStringTableColumn evaluated: [ :node | node name ]);
			         width: 200;
			         yourself);
		        addColumn: self newReleaseColumn;
		        children: [ :node | node children ];
		        yourself.
	self textColumns do: [ :each |
		| column |
		column := SpStringTableColumn title: each key key evaluated: each value.
		each key value ifNotNil: [ :width | column width: width ].
		tree addColumn: column ].
	^ tree
]

{ #category : 'initialization' }
StBaselinerReleasePresenter >> newReleaseColumn [
	"A check box per row, enabled only for a project needing a release. Written as a column view column, not as an SpCheckBoxTableColumn: that one cannot disable a row, and registers its handlers again each time a row presenter is bound to another project. Here the handler is registered once, when the row presenter is made, and finds its project in the row presenter"

	^ SpColumnViewColumn new
		  title: 'Release';
		  width: 60;
		  setup: [ :cell |
			  | checkBox |
			  checkBox := cell newCheckBox.
			  checkBox whenChangedDo: [ :state | self releaseCheckBox: checkBox changedTo: state ].
			  checkBox ];
		  bind: [ :checkBox :node |
			  checkBox
				  propertyAt: #node put: node;
				  enabled: node isSelectable;
				  state: (self model isSelected: node) ];
		  yourself
]

{ #category : 'actions' }
StBaselinerReleasePresenter >> openFromImage [
	"Ask for a BaselineOf class of the image and show its release, its repositories read through the access of the release shown"

	(StBaselinerPresenter chooseBaselineClassFrom: self) ifNotNil: [ :baselineClass |
		self model: (self class build: (BslReleaseTree on: (BslBaselineDocument onClass: baselineClass) access: self model access)) ]
]

{ #category : 'actions' }
StBaselinerReleasePresenter >> openRepositoryOf: aNode [
	"Open the main window of Iceberg, the list of its repositories, with the clone of aNode selected"

	(self icebergRepositoryOf: aNode) ifNotNil: [ :repository |
		| browser list |
		browser := IceTipRepositoriesBrowser new.
		browser open.
		list := browser projectsPanelRepositoryList.
		list items detect: [ :each | each entity = repository ] ifFound: [ :item | list selectItem: item ] ]
]

{ #category : 'private - showing' }
StBaselinerReleasePresenter >> pathOf: aNode [
	"The indexes leading to aNode from the root, through the parents it was first met through, which are met before it"

	| parent |
	aNode isRoot ifTrue: [ ^ #( 1 ) ].
	parent := aNode parents first.
	^ (self pathOf: parent) copyWith: (parent children indexOf: aNode)
]

{ #category : 'accessing' }
StBaselinerReleasePresenter >> planButton [

	^ planButton
]

{ #category : 'private - menus' }
StBaselinerReleasePresenter >> projectMenu [
	"A menu with the actions on the selected project of the tree: browse the code of its baseline (when loaded in the image), edit it in the Baseliner, or open the Iceberg repository browser on its clone; for a flagged dependency, the actions the Baseliner offers on the findings about it (findingActionsFor:)"

	| menu node |
	menu := self newMenu.
	node := projectTree selectedItem ifNil: [ ^ menu ].
	menu addGroup: [ :group |
		group
			addItem: [ :item |
				item
					name: 'Browse baseline';
					icon: (self iconNamed: #nautilus);
					help: 'Open a code browser on the BaselineOf class of the selected project, when it is loaded in the image';
					enabled: (self model baselineClassOf: node) isNotNil;
					action: [ self browseBaselineOf: node ] ];
			addItem: [ :item |
				item
					name: 'Edit baseline';
					icon: (self iconNamed: #edit);
					help: 'Open the Baseliner on the baseline of the selected project';
					action: [ self editBaselineOf: node ] ];
			addItem: [ :item |
				item
					name: 'Open repository';
					icon: (self iconNamed: #git);
					help: 'Open the Iceberg repositories window with the clone of the selected project selected, when there is one';
					enabled: (self icebergRepositoryOf: node) isNotNil;
					action: [ self openRepositoryOf: node ] ];
			addItem: [ :item |
				item
					name: 'Commit...';
					icon: (self iconNamed: #git);
					help: 'Open the commit window of Iceberg on the clone of the selected project, enabled when it has changes in the image not committed: a project with uncommitted changes is not ready to release';
					enabled: (self hasUncommittedChanges: node);
					action: [ self commitRepositoryOf: node ] ] ].
	(self findingActionsFor: node) ifNotEmpty: [ :actions |
		menu addGroup: [ :group |
			actions do: [ :each |
				group addItem: [ :item |
					item
						name: each key;
						action: each value ] ] ] ].
	^ menu
]

{ #category : 'accessing' }
StBaselinerReleasePresenter >> projectTree [

	^ projectTree
]

{ #category : 'accessing' }
StBaselinerReleasePresenter >> proposalButtons [

	^ proposalButtons
]

{ #category : 'actions' }
StBaselinerReleasePresenter >> refresh [
	"Fetch every repository and check every project again"

	self class build: self model.
	self modelChanged
]

{ #category : 'accessing' }
StBaselinerReleasePresenter >> refusalLabel [

	^ refusalLabel
]

{ #category : 'accessing' }
StBaselinerReleasePresenter >> releaseButton [

	^ releaseButton
]

{ #category : 'actions' }
StBaselinerReleasePresenter >> releaseCheckBox: aCheckBox changedTo: aBoolean [
	"The user checked or unchecked the box of a row. Binding a box to its project also sets it: nothing then changes"

	| node |
	node := aCheckBox propertyAt: #node ifAbsent: [ ^ self ].
	aBoolean = (self model isSelected: node) ifTrue: [ ^ self ].
	aBoolean
		ifTrue: [ self selectForRelease: node ]
		ifFalse: [ self deselectForRelease: node ]
]

{ #category : 'actions' }
StBaselinerReleasePresenter >> releaseSelection [
	"Show the plan of the release; once the user accepts it, run it and show what was done"

	| confirmation |
	confirmation := (self instantiate: StBaselinerReleasePlanPresenter on: self model plan) asModalWindow
		                title: 'Release of ' , self model root name;
		                addButton: 'Cancel' do: [ :window | window close ];
		                addDefaultButton: 'Release' do: [ :window |
			                window
				                beOk;
				                close ];
		                yourself.
	confirmation open.
	confirmation isOk ifFalse: [ ^ self ].
	self showReport: self runRelease
]

{ #category : 'actions' }
StBaselinerReleasePresenter >> runRelease [
	"Make the steps of the plan, then read the tree again: what is released is no longer to release. Answer the BslReleaseRunner, which tells what was done"

	| runner |
	runner := self model runner.
	[ :job |
		job title: 'Releasing ' , self model root name.
		runner run ] asJob run.
	self refresh.
	^ runner
]

{ #category : 'actions' }
StBaselinerReleasePresenter >> selectForRelease: aNode [
	"Release aNode, with its first proposed tag. The tree is read again (its dependencies are now those of its checked-out commit), keeping the row selected"

	self model selectForRelease: aNode.
	self treeChanged
]

{ #category : 'private - showing' }
StBaselinerReleasePresenter >> showNode: aNode [
	"Show the state of aNode, where it comes from, its tag when it is selected, and the commits after its current version; nothing when no project is selected"

	self showTagOf: aNode.
	aNode ifNil: [
		detailsText text: ''.
		commitsLabel label: ''.
		commitList items: #(  ).
		^ self ].
	detailsText text: (self descriptionOf: aNode).
	commitsLabel label: (aNode currentTag ifNil: [ '' ] ifNotNil: [ :tag | 'Commits after ' , tag name ]).
	commitList items: (aNode commits ifNil: [ #(  ) ])
]

{ #category : 'actions' }
StBaselinerReleasePresenter >> showPlan [
	"Show the plan of the release of the selected projects with their tags"

	((self instantiate: StBaselinerReleasePlanPresenter on: self model plan) asModalWindow
		 title: 'Release plan of ' , self model root name;
		 addButton: 'Close' do: [ :window | window close ];
		 yourself) open
]

{ #category : 'private - showing' }
StBaselinerReleasePresenter >> showProposal: aTagName on: aButton kind: aString [
	"aButton proposes aTagName, the next aString (Patch, Minor, Major) version; disabled without a tag"

	aButton
		propertyAt: #tag put: aTagName;
		enabled: aTagName isNotNil;
		label: (aTagName ifNil: [ aString ] ifNotNil: [
			 '{1} {2}' format: {
				 aString.
				 aTagName } ])
]

{ #category : 'private - showing' }
StBaselinerReleasePresenter >> showReport: aReleaseRunner [

	((self instantiate: StBaselinerReleasePlanPresenter on: aReleaseRunner) asModalWindow
		 title: ('Release of {1}: {2}' format: {
			  self model root name.
			  (aReleaseRunner isSuccess
				   ifTrue: [ 'done' ]
				   ifFalse: [ 'failed' ]) });
		 addButton: 'Close' do: [ :window | window close ];
		 yourself) open
]

{ #category : 'private - showing' }
StBaselinerReleasePresenter >> showTagOf: aNode [
	"The tag of aNode can be chosen when it is selected: typed, or one of the three proposals (patch, minor, major)"

	| selected proposals |
	selected := aNode isNotNil and: [ self model isSelected: aNode ].
	tagInput
		enabled: selected;
		text: (selected
			 ifTrue: [ self model tagOf: aNode ]
			 ifFalse: [ '' ]).
	refusalLabel label: ''.
	proposals := selected
		             ifTrue: [ self model proposedTagsOf: aNode ]
		             ifFalse: [ #( nil nil nil ) ].
	proposalButtons doWithIndex: [ :button :index |
		self showProposal: (proposals at: index) on: button kind: (#( 'Patch' 'Minor' 'Major' ) at: index) ]
]

{ #category : 'accessing' }
StBaselinerReleasePresenter >> tagInput [

	^ tagInput
]

{ #category : 'layout' }
StBaselinerReleasePresenter >> tagLayout [
	"The tag of the selected project, and the three proposals"

	| row |
	row := SpBoxLayout newLeftToRight
		       spacing: 5;
		       add: 'New version' expand: false;
		       add: tagInput withConstraints: [ :constraints | constraints width: 90 ];
		       yourself.
	proposalButtons do: [ :each | row add: each expand: false ].
	^ row
]

{ #category : 'actions' }
StBaselinerReleasePresenter >> tagTyped: aString [
	"Release the selected project as aString when the tree accepts it; otherwise say why"

	| node |
	node := projectTree selectedItem.
	(node isNotNil and: [ self model isSelected: node ]) ifFalse: [ ^ self ].
	(self model refusalOf: aString for: node)
		ifNil: [
			refusalLabel label: ''.
			self model tag: node as: aString.
			projectTree refresh ]
		ifNotNil: [ :refusal | refusalLabel label: refusal ]
]

{ #category : 'private - columns' }
StBaselinerReleasePresenter >> textColumns [
	"The columns after the project, as title -> width -> the text of a node: its state, its current version, the version chosen to release it, the number of commits after its current version, and why it has this state. A nil width takes the rest of the row"

	^ {
		  ('State' -> 110 -> [ :node | node stateName ]).
		  ('Current version' -> 80 -> [ :node | self currentTagOf: node ]).
		  ('New version' -> 80 -> [ :node | (self model tagOf: node) ifNil: [ '' ] ]).
		  ('Commits' -> 70 -> [ :node | self commitCountOf: node ]).
		  ('Details' -> nil -> [ :node | node detailText ]) }
]

{ #category : 'private - columns' }
StBaselinerReleasePresenter >> textsOf: aNode [
	"The texts the row of aNode shows after its name"

	^ self textColumns collect: [ :each | each value value: aNode ]
]

{ #category : 'accessing' }
StBaselinerReleasePresenter >> toolbar [

	^ toolbar
]

{ #category : 'private - showing' }
StBaselinerReleasePresenter >> treeChanged [
	"Show the tree read again into new nodes, with the row of the same project selected"

	| selectedName |
	selectedName := projectTree selectedItem ifNotNil: [ :node | node name ].
	self modelChanged.
	selectedName ifNotNil: [ (self model nodeNamed: selectedName) ifNotNil: [ :node | projectTree selectPath: (self pathOf: node) ] ]
]

{ #category : 'private - showing' }
StBaselinerReleasePresenter >> updateButtons [

	| hasSteps |
	hasSteps := self model plan steps isNotEmpty.
	planButton enabled: hasSteps.
	releaseButton enabled: hasSteps
]

{ #category : 'accessing' }
StBaselinerReleasePresenter >> windowTitle [

	^ self model ifNil: [ 'Release' ] ifNotNil: [ :tree | 'Release of ' , tree root name ]
]

{ #category : 'private - menus' }
StBaselinerReleasePresenter >> withoutRepeatedLabels: aCollectionOfActions [
	"The associations from a label to a block of aCollectionOfActions, the first one of each label only: several findings can offer the same action"

	| labels |
	labels := Set new.
	^ aCollectionOfActions reject: [ :each |
		  (labels includes: each key) or: [
			  labels add: each key.
			  false ] ]
]
