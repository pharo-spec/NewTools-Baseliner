"
I am the release window of a project: for its baseline and every project it depends on, transitively, I show whether it needs a release and, when it cannot be released, why. Nothing is changed: I only read (and fetch) the repositories. Choosing the projects to release, their tags, and running the release come in the next steps of the release plan.

My model is a built `BslReleaseTree`. Its projects are rows of a tree table, each under the projects depending on it: icon and name, state, latest `vX.Y.Z` tag, number of commits after it, and details (the reason of the state, or what changed since the tag). Below, the selected project: its state, its repository as its parents pin it, who depends on it, and the subject lines of its commits after its latest tag.

## Examples

```
StBaselinerReleasePresenter exampleRecorded.
StBaselinerReleasePresenter exampleNewToolsBaseliner
```

## Design Rationale

- I only show the tree: the states and their reasons are decided by `BslReleaseTree` (its class comment lists the checks), the texts by `BslReleaseNode` (`stateName`, `detailText`, `stateText`).
- Every project is reachable without opening a row: the rows having dependencies are opened under the parent each project was first met through. A project shared by several parents, or met again through a cycle, appears under each of them but is opened once.
- The commits are counted from the latest version tag only: a project without one shows no count, its details say ""no version tag yet"".
- Building the tree fetches every repository and may clone some: it runs as a job showing that the repositories are being read (`build:`), before I open and on Refresh.

## Usage

1. `StBaselinerReleasePresenter class>>openOnClass:` opens me on a `BaselineOf` class of the image, read from its Iceberg clone; `openOn:access:` on a document read through any `BslRepositoryAccess`. The ""Release..."" button of `StBaselinerPresenter` (`openRelease`) opens me on the baseline it shows.
2. Refresh (`refresh`) builds my tree again, reading every repository again, and shows the new one.

## Implementation Notes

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
		'commitsLabel'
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

{ #category : 'private - columns' }
StBaselinerReleasePresenter >> commitCountOf: aNode [
	"Counted from the latest version tag only: without one, the commits are not counted"

	^ aNode latestTag ifNil: [ '' ] ifNotNil: [ aNode commits size printString ]
]

{ #category : 'accessing' }
StBaselinerReleasePresenter >> commitList [

	^ commitList
]

{ #category : 'initialization' }
StBaselinerReleasePresenter >> connectPresenters [

	projectTree whenSelectedItemChangedDo: [ :node | self showNode: node ]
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
				    add: detailsText;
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

{ #category : 'accessing' }
StBaselinerReleasePresenter >> detailsText [

	^ detailsText
]

{ #category : 'private - showing' }
StBaselinerReleasePresenter >> expandProjects [
	"Open the row of every project having dependencies, under the parent it was first met through: a shared project or a cycle is not opened again"

	self model nodes do: [ :each | each children ifNotEmpty: [ projectTree expandPath: (self pathOf: each) ] ]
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

	toolbar := self newToolbar
		           add: (self newToolbarButton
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

{ #category : 'private - columns' }
StBaselinerReleasePresenter >> latestTagOf: aNode [

	^ aNode latestTag ifNil: [ '' ] ifNotNil: [ :tag | tag name ]
]

{ #category : 'initialization' }
StBaselinerReleasePresenter >> modelChanged [
	"Show the projects of the new tree, every one reachable without opening a row"

	self model ifNil: [ ^ self ].
	projectTree roots: { self model root }.
	self expandProjects.
	self showNode: nil.
	self withWindowDo: [ :window | window title: self windowTitle ]
]

{ #category : 'initialization' }
StBaselinerReleasePresenter >> newProjectTree [
	"One row per project, its dependencies below it: its icon and name, then the textColumns"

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
		        children: [ :node | node children ];
		        yourself.
	self textColumns do: [ :each |
		| column |
		column := SpStringTableColumn title: each key key evaluated: each value.
		each key value ifNotNil: [ :width | column width: width ].
		tree addColumn: column ].
	^ tree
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
StBaselinerReleasePresenter >> projectTree [

	^ projectTree
]

{ #category : 'actions' }
StBaselinerReleasePresenter >> refresh [
	"Fetch every repository and check every project again"

	self class build: self model.
	self modelChanged
]

{ #category : 'private - showing' }
StBaselinerReleasePresenter >> showNode: aNode [
	"Show the state of aNode, where it comes from, and the commits after its latest version tag; nothing when no project is selected"

	aNode ifNil: [
		detailsText text: ''.
		commitsLabel label: ''.
		commitList items: #(  ).
		^ self ].
	detailsText text: (self descriptionOf: aNode).
	commitsLabel label: (aNode latestTag ifNil: [ '' ] ifNotNil: [ :tag | 'Commits after ' , tag name ]).
	commitList items: (aNode commits ifNil: [ #(  ) ])
]

{ #category : 'private - columns' }
StBaselinerReleasePresenter >> textColumns [
	"The columns after the project, as title -> width -> the text of a node: its state, its latest version tag, the number of commits after it, and why it has this state. A nil width takes the rest of the row"

	^ {
		  ('State' -> 110 -> [ :node | node stateName ]).
		  ('Latest tag' -> 80 -> [ :node | self latestTagOf: node ]).
		  ('Commits' -> 70 -> [ :node | self commitCountOf: node ]).
		  ('Details' -> nil -> [ :node | node detailText ]) }
]

{ #category : 'private - columns' }
StBaselinerReleasePresenter >> textsOf: aNode [
	"The texts the row of aNode shows after its name"

	^ self textColumns collect: [ :each | each value value: aNode ]
]

{ #category : 'accessing' }
StBaselinerReleasePresenter >> windowTitle [

	^ self model ifNil: [ 'Release' ] ifNotNil: [ :tree | 'Release of ' , tree root name ]
]
