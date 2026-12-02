"
I am the plan of a release: the ordered steps that tag the projects selected in a `BslReleaseTree` and pin them again in the baselines of their parents, bottom-up, and the notes on what the release leaves as it is. I am shown to the user before anything runs.

## Examples

```
BslReleasePlan exampleRecorded
```

## Design Rationale

- Bottom-up (release plan item 5): a project is released after the projects it depends on, so that its baseline can pin their new tags. I walk the tree depth first and list a project after its dependencies; a project met again (shared, or in a cycle) is planned once.
- A project released: one pin step for all its dependencies released, one commit (""Pin Clap to v1.0.1, Commander to v2.0.1""), a push, its tag, and the push of its tag. It is tagged on what was pushed: a tag must point at a commit everyone can load.
- The root not released: its baseline is pinned again and committed, not pushed nor tagged (item 5).
- Another project not released keeps its pins: the new tags of its dependencies are not loaded through it. A note says so, and one for each dependency a released project keeps at its tag although it has something to release or cannot be released (item 7).
- I am a value: I hold steps (`BslReleaseStep`) and texts, not the tree, so that what was shown is what will run.

## Usage

Created by `BslReleaseTree>>plan` (`onTree:`) each time the plan is needed: I do not follow the later choices of the user. `steps` are run in order by the release runner (step 6 of the release plan); `text` and `stepTexts` show them, `notes` say what is kept.
"
Class {
	#name : 'BslReleasePlan',
	#superclass : 'Object',
	#instVars : [
		'steps',
		'notes'
	],
	#category : 'NewTools-Baseliner-Release',
	#package : 'NewTools-Baseliner-Release'
}

{ #category : 'examples' }
BslReleasePlan class >> exampleRecorded [
	"The text of a plan, as the release window shows it"

	<example>
	^ self instanceRecorded text inspect
]

{ #category : 'instances' }
BslReleasePlan class >> instanceRecorded [
	"Clap released as v1.0.1 from a recorded tree: tagged, then pinned by Root, which keeps Shapes, not supported"

	<sampleInstance>
	| tree |
	tree := BslReleaseTree instanceRecorded.
	tree selectForRelease: (tree nodeNamed: 'Clap').
	^ self onTree: tree
]

{ #category : 'instance creation' }
BslReleasePlan class >> onTree: aReleaseTree [
	"The plan releasing the projects selected in aReleaseTree with their tags, bottom-up"

	^ self new
		  setTree: aReleaseTree;
		  yourself
]

{ #category : 'private - planning' }
BslReleasePlan >> bottomUpNodesOf: aReleaseTree [
	"Every project of aReleaseTree after the projects it depends on (depth first, post-order from the root); a project met again, through another parent or a cycle, is not listed again"

	| ordered visit |
	ordered := OrderedCollection new.
	visit := nil.
	visit := [ :node |
		         (ordered includes: node) ifFalse: [
			         ordered add: node.
			         node children do: [ :each | visit value: each ].
			         ordered
				         remove: node;
				         add: node ] ].
	visit value: aReleaseTree root.
	^ ordered
]

{ #category : 'accessing' }
BslReleasePlan >> isEmpty [

	^ steps isEmpty
]

{ #category : 'private - planning' }
BslReleasePlan >> note: aNode notPinnedBy: aParent in: aReleaseTree [

	notes add: ('{1} is not released: it keeps {2} at {3}, not {4}' format: {
		 aParent name.
		 aNode name.
		 aNode pinnedTagName.
		 (aReleaseTree tagOf: aNode) })
]

{ #category : 'private - planning' }
BslReleasePlan >> noteDependenciesKeptBy: aNode in: aReleaseTree [
	"aNode, released or committed, keeps its pin on its dependencies not released: say so for those with something to release, or that cannot be released"

	| kept |
	kept := aNode children reject: [ :each | (aReleaseTree isSelected: each) or: [ each state = #upToDate ] ].
	notes addAll: (kept collect: [ :each |
		 '{1} keeps {2} at {3} ({4})' format: {
			 aNode name.
			 each name.
			 each pinnedTagName.
			 each stateText } ])
]

{ #category : 'accessing' }
BslReleasePlan >> notes [
	"What the plan leaves as it is and the user should know: dependencies kept at their tag, new tags not pinned"

	^ notes
]

{ #category : 'private - planning' }
BslReleasePlan >> pin: someNodes in: aNode of: aReleaseTree pushing: aBoolean [
	"Pin someNodes to their new tags in the baseline of aNode, in one commit, pushed when aNode is released. Each node is pinned under every name the baseline of aNode declares it with (its aliases there), each keeping its own repository"

	| pin |
	pin := BslPinStep project: aNode pins: (someNodes flatCollect: [ :each |
		        | tag aliases |
		        tag := aReleaseTree tagOf: each.
		        aliases := each aliasesIn: aNode name.
		        aliases
			        ifEmpty: [ { (each name -> (each repository withVersion: tag)) } ]
			        ifNotEmpty: [ aliases collect: [ :alias | alias key -> (alias value withVersion: tag) ] ] ]).
	steps
		add: pin;
		add: (BslCommitStep project: aNode message: 'Pin ' , pin pinsText).
	aBoolean ifTrue: [ steps add: (BslPushStep project: aNode) ]
]

{ #category : 'private - planning' }
BslReleasePlan >> plan: aNode in: aReleaseTree [
	"Add the steps of aNode. Released, it pins again its dependencies released (one commit), pushes, then is tagged and the tag pushed. The root, not released, only pins and commits. Another project, not released, keeps its pins: a note says so"

	| released pinned |
	released := aReleaseTree isSelected: aNode.
	pinned := aNode children select: [ :each | aReleaseTree isSelected: each ].
	(released or: [ aNode isRoot ]) ifFalse: [
		pinned do: [ :each | self note: each notPinnedBy: aNode in: aReleaseTree ].
		^ self ].
	(released or: [ pinned isNotEmpty ]) ifFalse: [ ^ self ].
	self noteDependenciesKeptBy: aNode in: aReleaseTree.
	pinned ifNotEmpty: [
		self
			pin: pinned
			in: aNode
			of: aReleaseTree
			pushing: released ].
	released ifTrue: [
		steps
			add: (BslTagStep project: aNode tag: (aReleaseTree tagOf: aNode));
			add: (BslPushTagStep project: aNode tag: (aReleaseTree tagOf: aNode)) ]
]

{ #category : 'printing' }
BslReleasePlan >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		print: steps size;
		nextPutAll: ' steps)'
]

{ #category : 'initialization' }
BslReleasePlan >> setTree: aReleaseTree [

	steps := OrderedCollection new.
	notes := OrderedCollection new.
	(self bottomUpNodesOf: aReleaseTree) do: [ :each | self plan: each in: aReleaseTree ]
]

{ #category : 'accessing' }
BslReleasePlan >> stepTexts [

	^ steps collect: [ :each | each text ]
]

{ #category : 'accessing' }
BslReleasePlan >> steps [
	"The BslReleaseStep to run, in order"

	^ steps
]

{ #category : 'printing' }
BslReleasePlan >> text [
	"The plan as the release window shows it before running it: the numbered steps under the project they change, then the notes"

	^ String streamContents: [ :stream |
		  | project |
		  project := nil.
		  steps doWithIndex: [ :each :index |
			  each projectName = project ifFalse: [
				  project := each projectName.
				  stream position > 0 ifTrue: [ stream cr ].
				  stream nextPutAll: project ].
			  stream
				  cr;
				  nextPutAll: '  ';
				  print: index;
				  nextPutAll: '. ';
				  nextPutAll: each description capitalized ].
		  notes ifNotEmpty: [
			  stream
				  cr;
				  cr;
				  nextPutAll: 'Notes'.
			  notes do: [ :each |
				  stream
					  cr;
					  nextPutAll: '- ';
					  nextPutAll: each ] ] ]
]
