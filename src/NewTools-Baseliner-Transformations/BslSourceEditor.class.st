"
I compute the text edits of a transformation on the sources of a `BslBaselineDocument`, and turn them into the changes of its methods.

A transformation asks me where things are (`declarationsNamed:kind:`, `nodeOf:` a declaration, `listsNaming:`, `requirementListsOf:`, `namesIn:`) and records edits with the operations I offer at the level of a baseline: add or remove a name in a list (`add:toList:in:`, `removeName:fromList:in:`), rename it (`rename:to:inList:in:`), remove a message (`removeMessage:in:`), add a statement to a block (`appendStatement:to:in:`) or a declaration to the block of an attribute (`addDeclaration:for:`). `changes` answers one `BslMethodChange` per method touched.

## Examples

```
BslSourceEditor instanceWithEdits
```

## Design Rationale

- I edit text at positions of my own parse trees of the methods: the rest of the source keeps its layout and comments. A declaration found by the document comes from another parse, so `nodeOf:` finds the same node in mine.
- Removals are recorded, then computed together when `changes` is asked: removing a message of a cascade, or a statement of a block, depends on which neighbours are kept (the semicolon or the period to remove with it, a cascade or a block left empty).
- The text I add follows the method: its line ending, the indentation of the last statement, one line for a block written on one line.
- An edit inside the text another edit removes is dropped, and identical edits are kept once (a helper method walked from two `for:` blocks gives the same declaration twice).
- I refuse what I cannot edit safely (`BslTransformationRefused`): a computed list, a message that is not a statement or a message of a cascade, and a change whose method would no longer parse.

## Usage

`BslTransformation>>changesIn:` creates one editor per use, passes it to `checkPreconditionsIn:` and `editWith:`, then asks its `changes`. I am not reused.
"
Class {
	#name : 'BslSourceEditor',
	#superclass : 'Object',
	#instVars : [
		'document',
		'edits',
		'methodNodes',
		'removals'
	],
	#category : 'NewTools-Baseliner-Transformations-Editing',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Editing'
}

{ #category : 'instances' }
BslSourceEditor class >> instanceWithEdits [
	"An editor on the demo baseline with the edits of a transformation recorded"

	<sampleInstance>
	| editor |
	editor := self on: BslBaselineDocument instanceWithProblems.
	BslRemovePackage instanceDemoCore editWith: editor.
	^ editor
]

{ #category : 'instance creation' }
BslSourceEditor class >> on: aDocument [

	^ self new
		  setDocument: aDocument;
		  yourself
]

{ #category : 'private - removals' }
BslSourceEditor >> add: aStatementNode in: aSelector to: anIdentityDictionary [

	aStatementNode parent isSequence ifFalse: [
		BslTransformationRefused signal:
			('{1} is not a statement: it cannot be removed' format: { (self textOf: aStatementNode in: aSelector) }) ].
	(anIdentityDictionary at: aStatementNode parent ifAbsentPut: [ aSelector -> IdentitySet new ]) value add: aStatementNode
]

{ #category : 'editing - lists' }
BslSourceEditor >> add: aName toList: aListNode in: aSelector [
	"Add aName at the end of aListNode, a literal array or a single name, which becomes a literal array"

	self checkEditable: aListNode in: aSelector.
	(aListNode isLiteralArray and: [ aListNode contents isNotEmpty ]) ifTrue: [
		^ self insert: ' ' , aName printString at: aListNode contents last stop + 1 in: aSelector ].
	self replace: aListNode in: aSelector with: (self literalArrayOf: (self namesIn: aListNode) , { aName })
]

{ #category : 'editing' }
BslSourceEditor >> addDeclaration: aString for: anAttribute [
	"Add the statement aString to the baseline method: in its for: anAttribute do: block, in its body when it has no for: block and anAttribute is #common, otherwise in a new for: anAttribute do: block"

	| selector method forBlocks block |
	selector := self baselineSelector.
	method := self methodNodeOf: selector.
	forBlocks := self forBlocksIn: method.
	block := forBlocks detect: [ :each | each arguments first value = anAttribute ] ifNone: [ nil ].
	block ifNotNil: [ ^ self appendStatement: aString to: block arguments last in: selector ].
	(anAttribute = #common and: [ forBlocks isEmpty ]) ifTrue: [ ^ self appendStatement: aString to: method in: selector ].
	self appendStatement: (self forBlock: anAttribute with: aString in: method) to: method in: selector
]

{ #category : 'private - removals' }
BslSourceEditor >> addRemovalEdits [
	"Turn my removals into edits: a cascade whose messages all go is removed as a statement, and the statements removed from one sequence are computed together"

	| cascades statements |
	cascades := IdentityDictionary new.
	statements := IdentityDictionary new.
	removals do: [ :each |
		| node |
		node := each value.
		node parent isCascade
			ifTrue: [ (cascades at: node parent ifAbsentPut: [ each key -> IdentitySet new ]) value add: node ]
			ifFalse: [ self add: node in: each key to: statements ] ].
	cascades keysAndValuesDo: [ :cascade :removed |
		(cascade messages allSatisfy: [ :each | removed value includes: each ])
			ifTrue: [ self add: cascade in: removed key to: statements ]
			ifFalse: [ self removeMessages: removed value ofCascade: cascade in: removed key ] ].
	statements keysAndValuesDo: [ :sequence :removed | self removeStatements: removed value ofSequence: sequence in: removed key ].
	removals removeAll
]

{ #category : 'editing' }
BslSourceEditor >> appendStatement: aString to: aBlockOrMethodNode in: aSelector [
	"Add aString as the last statement of aBlockOrMethodNode: on the same line in a block written on one line, on a new line with the indentation of the last statement otherwise"

	| statements last period separator |
	statements := aBlockOrMethodNode body statements.
	statements ifEmpty: [
		aBlockOrMethodNode isBlock ifTrue: [
			^ self
				  replaceFrom: aBlockOrMethodNode left + 1
				  to: aBlockOrMethodNode right - 1
				  in: aSelector
				  with: ' ' , aString , ' ' ].
		^ self
			  insert: (self newlineIn: aSelector) , String tab , aString
			  at: (self openingStopOf: aBlockOrMethodNode body) + 1
			  in: aSelector ].
	last := statements last.
	separator := (aBlockOrMethodNode isBlock and: [
		              (self lineStartOf: aBlockOrMethodNode left in: aSelector)
		              = (self lineStartOf: aBlockOrMethodNode right in: aSelector) ])
		             ifTrue: [ ' ' ]
		             ifFalse: [ (self newlineIn: aSelector) , (self indentationAt: last start in: aSelector) ].
	period := self periodAfter: last in: aSelector.
	period
		ifNil: [ self insert: '.' , separator , aString at: last stop + 1 in: aSelector ]
		ifNotNil: [ self insert: separator , aString at: period + 1 in: aSelector ]
]

{ #category : 'querying' }
BslSourceEditor >> baselineSelector [

	^ document baselineSelector
]

{ #category : 'private - changes' }
BslSourceEditor >> changeOf: aSelector with: someEdits [
	"The change of the method aSelector made by someEdits, applied from the end of the source so that the positions of the others stay valid"

	| source newSource |
	source := self sourceOf: aSelector.
	newSource := (someEdits asSortedCollection: [ :a :b | a start > b start or: [ a start = b start and: [ a stop >= b stop ] ] ])
		             inject: source
		             into: [ :text :edit | edit applyTo: text ].
	(OCParser parseFaultyMethod: newSource) isFaulty ifTrue: [
		BslTransformationRefused signal: ('The change of {1} would not compile' format: { aSelector }) ].
	^ BslMethodChange selector: aSelector oldSource: source newSource: newSource
]

{ #category : 'accessing' }
BslSourceEditor >> changes [
	"One BslMethodChange per method my edits touch, in the order of the methods of the document. An edit inside the text another edit removes or replaces is dropped"

	| unique bySelector |
	self addRemovalEdits.
	unique := edits asSet asArray.
	bySelector := (unique reject: [ :each | self isEdit: each coveredByOneOf: unique ]) groupedBy: [ :each | each selector ].
	^ document selectors
		  select: [ :each | bySelector includesKey: each ]
		  thenCollect: [ :each | self changeOf: each with: (bySelector at: each) ]
]

{ #category : 'editing - lists' }
BslSourceEditor >> checkEditable: aListNode in: aSelector [

	(self namesIn: aListNode) ifNil: [
		BslTransformationRefused signal: ('{1} is computed: it cannot be changed' format: { (self textOf: aListNode in: aSelector) }) ]
]

{ #category : 'querying' }
BslSourceEditor >> declarationMethods [

	^ document declarationMethods
]

{ #category : 'querying' }
BslSourceEditor >> declarationsNamed: aName [
	"The declarations of aName under every for: block"

	^ document declarations select: [ :each | each name = aName ]
]

{ #category : 'querying' }
BslSourceEditor >> declarationsNamed: aName kind: aKind [

	^ (self declarationsNamed: aName) select: [ :each | each kind = aKind ]
]

{ #category : 'accessing' }
BslSourceEditor >> document [

	^ document
]

{ #category : 'editing' }
BslSourceEditor >> forBlock: anAttribute with: aString in: aMethodNode [
	"The text of a new for: anAttribute do: block holding the statement aString, indented as the last statement of aMethodNode"

	| indentation newline |
	newline := self newlineIn: aMethodNode selector.
	indentation := aMethodNode body statements
		               ifEmpty: [ String tab ]
		               ifNotEmpty: [ :statements | self indentationAt: statements last start in: aMethodNode selector ].
	^ '{1} for: {2} do: [{3}{4}{5}{6} ]' format: {
		  self specName.
		  anAttribute storeString.
		  newline.
		  indentation.
		  String tab.
		  aString }
]

{ #category : 'querying' }
BslSourceEditor >> forBlocksIn: aMethodNode [
	"The spec for: ... do: [ ... ] statements of the body of aMethodNode"

	^ aMethodNode body statements select: [ :each |
		  each isMessage and: [
			  each selector = #for:do: and: [ each arguments first isLiteralNode and: [ each arguments last isBlock ] ] ] ]
]

{ #category : 'private - text' }
BslSourceEditor >> indentationAt: aPosition in: aSelector [
	"The tabs and spaces that begin the line of aPosition"

	| source start stop |
	source := self sourceOf: aSelector.
	start := self lineStartOf: aPosition in: aSelector.
	stop := start.
	[ stop <= source size and: [ self isBlank: (source at: stop) ] ] whileTrue: [ stop := stop + 1 ].
	^ source copyFrom: start to: stop - 1
]

{ #category : 'editing' }
BslSourceEditor >> insert: aString at: aPosition in: aSelector [
	"Insert aString before the character at aPosition"

	edits add: (BslSourceEdit selector: aSelector insert: aString at: aPosition)
]

{ #category : 'private - text' }
BslSourceEditor >> isBlank: aCharacter [

	^ aCharacter = Character space or: [ aCharacter = Character tab ]
]

{ #category : 'querying' }
BslSourceEditor >> isDeclared: aName [

	^ (self declarationsNamed: aName) isNotEmpty
]

{ #category : 'private - changes' }
BslSourceEditor >> isEdit: anEdit coveredByOneOf: aCollectionOfEdits [

	^ aCollectionOfEdits anySatisfy: [ :each | each covers: anEdit ]
]

{ #category : 'private - text' }
BslSourceEditor >> keywordStartOf: aMessageNode [
	"Where aMessageNode starts without its receiver"

	^ aMessageNode keywordsPositions first
]

{ #category : 'private - text' }
BslSourceEditor >> lineStartOf: aPosition in: aSelector [

	| source position |
	source := self sourceOf: aSelector.
	position := aPosition.
	[ position > 1 and: [ ((source at: position - 1) = Character cr or: [ (source at: position - 1) = Character lf ]) not ] ]
		whileTrue: [ position := position - 1 ].
	^ position
]

{ #category : 'querying' }
BslSourceEditor >> listArgumentsIn: aNode [
	"The arguments of aNode that list names: those of requires: and includes:, and the members of group:with: and group:overrides:"

	^ (aNode allChildren select: [ :each | each isMessage ]) flatCollect: [ :each |
		  (#( #requires: #includes: ) includes: each selector)
			  ifTrue: [ { each arguments first } ]
			  ifFalse: [
				  (#( #group:with: #group:overrides: ) includes: each selector)
					  ifTrue: [ { each arguments last } ]
					  ifFalse: [ #(  ) ] ] ]
]

{ #category : 'querying' }
BslSourceEditor >> listsNaming: aName [
	"Associations from a selector to each list of its method naming aName: requirements, included names and group members"

	^ self declarationMethods flatCollect: [ :selector |
		  ((self listArgumentsIn: (self methodNodeOf: selector)) select: [ :each |
			   ((self namesIn: each) ifNil: [ #(  ) ]) includes: aName ]) collect: [ :each | selector -> each ] ]
]

{ #category : 'private - text' }
BslSourceEditor >> literalArrayOf: aCollectionOfNames [

	^ String streamContents: [ :stream |
		  stream nextPutAll: '#( '.
		  aCollectionOfNames do: [ :each | stream print: each asString ] separatedBy: [ stream space ].
		  stream nextPutAll: ' )' ]
]

{ #category : 'querying' }
BslSourceEditor >> methodNodeOf: aSelector [
	"My parse tree of the method aSelector: the positions of my edits are positions in its source"

	^ methodNodes at: aSelector ifAbsentPut: [ OCParser parseMethod: (self sourceOf: aSelector) ]
]

{ #category : 'querying' }
BslSourceEditor >> namesIn: aNode [
	"The names aNode lists, a literal array of strings or a single string; nil when they are computed"

	aNode isLiteralArray ifTrue: [
		(aNode contents allSatisfy: [ :each | each isLiteralNode and: [ each value isString ] ]) ifFalse: [ ^ nil ].
		^ aNode contents collect: [ :each | each value asString ] as: Array ].
	(aNode isLiteralNode and: [ aNode value isString ]) ifTrue: [ ^ { aNode value asString } ].
	^ nil
]

{ #category : 'private - text' }
BslSourceEditor >> newlineIn: aSelector [
	"The line ending of the source of aSelector"

	| source |
	source := self sourceOf: aSelector.
	(source includesSubstring: String crlf) ifTrue: [ ^ String crlf ].
	^ (source includes: Character lf)
		  ifTrue: [ String lf ]
		  ifFalse: [ String cr ]
]

{ #category : 'querying' }
BslSourceEditor >> nodeOf: aDeclaration [
	"The message node of aDeclaration in my parse tree of its method"

	^ (self methodNodeOf: aDeclaration selector) allChildren detect: [ :each |
		  each isMessage and: [ each start = aDeclaration node start and: [ each stop = aDeclaration node stop ] ] ]
]

{ #category : 'private - text' }
BslSourceEditor >> openingStopOf: aSequenceNode [
	"The last position before the first statement of aSequenceNode: the bracket or the bar of its block, its temporaries, or the pragmas or the arguments of its method"

	| owner |
	aSequenceNode temporaries ifNotEmpty: [ ^ aSequenceNode rightBar ].
	owner := aSequenceNode parent.
	owner isBlock ifTrue: [ ^ owner arguments ifEmpty: [ owner left ] ifNotEmpty: [ owner bar ] ].
	owner pragmas ifNotEmpty: [ :pragmas | ^ pragmas last stop ].
	^ owner arguments ifEmpty: [ owner selector size ] ifNotEmpty: [ :arguments | arguments last stop ]
]

{ #category : 'private - text' }
BslSourceEditor >> periodAfter: aNode in: aSelector [
	"The position of the period ending the statement aNode, or nil when it has none"

	| source position |
	source := self sourceOf: aSelector.
	position := aNode stop + 1.
	[ position <= source size and: [ (source at: position) isSeparator ] ] whileTrue: [ position := position + 1 ].
	(position <= source size and: [ (source at: position) = $. ]) ifFalse: [ ^ nil ].
	^ position
]

{ #category : 'editing - lists' }
BslSourceEditor >> remove: aName fromList: aListNode in: aSelector [
	"Remove the first aName from aListNode, leaving an empty literal array when it was the only name"

	| names index elements |
	self checkEditable: aListNode in: aSelector.
	names := self namesIn: aListNode.
	names size = 1 ifTrue: [ ^ self replace: aListNode in: aSelector with: (self literalArrayOf: #(  )) ].
	index := names indexOf: aName.
	elements := aListNode contents.
	index < elements size
		ifTrue: [ self removeFrom: (elements at: index) start to: (elements at: index + 1) start - 1 in: aSelector ]
		ifFalse: [ self removeFrom: (elements at: index - 1) stop + 1 to: (elements at: index) stop in: aSelector ]
]

{ #category : 'editing' }
BslSourceEditor >> removeDeclarationMessage: aMessageNode in: aSelector [
	"Remove aMessageNode, a message sent to the spec in the block of a declaration; when it is the only statement of that block, remove the block too (with: [ ... ]), so that the declaration becomes its short form"

	| statement block declaration |
	statement := aMessageNode parent isCascade
		             ifTrue: [ aMessageNode parent ]
		             ifFalse: [ aMessageNode ].
	block := statement parent parent.
	declaration := block parent.
	(statement == aMessageNode and: [
		 block isBlock and: [
			 block body statements size = 1 and: [
				 declaration isMessage and: [ declaration arguments size = 2 and: [ declaration arguments last == block ] ] ] ] ]) ifFalse: [
		^ self removeMessage: aMessageNode in: aSelector ].
	self
		replaceFrom: (self keywordStartOf: declaration)
		to: declaration stop
		in: aSelector
		with: (String streamContents: [ :stream |
			 stream
				 nextPutAll: declaration selector keywords first;
				 space;
				 nextPutAll: (self textOf: declaration arguments first in: aSelector) ])
]

{ #category : 'editing' }
BslSourceEditor >> removeFrom: aStart to: aStop in: aSelector [

	self
		replaceFrom: aStart
		to: aStop
		in: aSelector
		with: ''
]

{ #category : 'editing' }
BslSourceEditor >> removeMessage: aMessageNode in: aSelector [
	"Remove aMessageNode, a statement or a message of a cascade, of my parse tree of aSelector. The removals are computed together when the changes are asked, since removing several messages of one cascade or several statements of one block depends on what is kept"

	removals add: aSelector -> aMessageNode
]

{ #category : 'private - removals' }
BslSourceEditor >> removeMessages: anIdentitySet ofCascade: aCascadeNode in: aSelector [
	"Remove the messages of anIdentitySet from aCascadeNode, which keeps others: a message after a kept one goes with the semicolon before it, one before every kept message goes up to the next message"

	| messages |
	messages := aCascadeNode messages.
	messages doWithIndex: [ :each :index |
		(anIdentitySet includes: each) ifTrue: [
			((messages first: index - 1) anySatisfy: [ :previous | (anIdentitySet includes: previous) not ])
				ifTrue: [ self removeFrom: (aCascadeNode semicolons at: index - 1) to: each stop in: aSelector ]
				ifFalse: [ self removeFrom: (self keywordStartOf: each) to: (self keywordStartOf: (messages at: index + 1)) - 1 in: aSelector ] ] ]
]

{ #category : 'editing - lists' }
BslSourceEditor >> removeName: aName fromList: aListNode in: aSelector [
	"Remove aName from aListNode. A requires: naming only aName goes away, with the block of its declaration when nothing else is left in it"

	| message |
	message := aListNode parent.
	(message selector = #requires: and: [ (self namesIn: aListNode) size = 1 ]) ifTrue: [
		^ self removeDeclarationMessage: message in: aSelector ].
	self remove: aName fromList: aListNode in: aSelector
]

{ #category : 'private - removals' }
BslSourceEditor >> removeStatement: aStatementNode before: aNextStatementNode in: aSelector [

	| stop start |
	stop := (self periodAfter: aStatementNode in: aSelector) ifNil: [ aStatementNode stop ].
	(self lineStartOf: aNextStatementNode start in: aSelector) = (self lineStartOf: stop in: aSelector) ifTrue: [
		^ self removeFrom: aStatementNode start to: aNextStatementNode start - 1 in: aSelector ].
	start := self lineStartOf: aStatementNode start in: aSelector.
	(((self sourceOf: aSelector) copyFrom: start to: aStatementNode start - 1) allSatisfy: [ :each | self isBlank: each ]) ifTrue: [
		^ self removeFrom: start to: (self lineStartOf: aNextStatementNode start in: aSelector) - 1 in: aSelector ].
	start := aStatementNode start.
	[ self isBlank: ((self sourceOf: aSelector) at: start - 1) ] whileTrue: [ start := start - 1 ].
	self removeFrom: start to: stop in: aSelector
]

{ #category : 'private - removals' }
BslSourceEditor >> removeStatements: anIdentitySet ofSequence: aSequenceNode in: aSelector [
	"Remove the statements of anIdentitySet from aSequenceNode. A statement followed by a kept one goes with its lines; the statements after the last kept one go with the period before them"

	| statements |
	statements := aSequenceNode statements.
	statements doWithIndex: [ :each :index |
		(anIdentitySet includes: each) ifTrue: [
			((statements allButFirst: index) anySatisfy: [ :next | (anIdentitySet includes: next) not ])
				ifTrue: [ self removeStatement: each before: (statements at: index + 1) in: aSelector ]
				ifFalse: [
					self
						removeTrailingStatement: each
						after:
						((statements first: index - 1) reverse detect: [ :previous | (anIdentitySet includes: previous) not ] ifNone: [ nil ])
						of: aSequenceNode
						in: aSelector ] ] ]
]

{ #category : 'private - removals' }
BslSourceEditor >> removeTrailingStatement: aStatementNode after: aKeptStatementOrNil of: aSequenceNode in: aSelector [

	| stop opening |
	stop := (self periodAfter: aStatementNode in: aSelector) ifNil: [ aStatementNode stop ].
	opening := aKeptStatementOrNil ifNil: [ self openingStopOf: aSequenceNode ] ifNotNil: [ aKeptStatementOrNil stop ].
	self removeFrom: opening + 1 to: stop in: aSelector
]

{ #category : 'editing - lists' }
BslSourceEditor >> rename: aName to: aNewName inList: aListNode in: aSelector [

	self checkEditable: aListNode in: aSelector.
	aListNode isLiteralArray ifFalse: [ ^ self replace: aListNode in: aSelector with: aNewName printString ].
	aListNode contents do: [ :each |
		each value asString = aName ifTrue: [ self replace: each in: aSelector with: aNewName printString ] ]
]

{ #category : 'editing' }
BslSourceEditor >> replace: aNode in: aSelector with: aString [

	self
		replaceFrom: aNode start
		to: aNode stop
		in: aSelector
		with: aString
]

{ #category : 'editing' }
BslSourceEditor >> replaceFormatted: aNode in: aSelector with: aString [
	"Replace aNode by aString, an expression, formatted by the formatter of Pharo: its lines after the first indented as the line of aNode, with the line ending of the method. For a transformation replacing a declaration by a more complex one"

	| indentation newline lines |
	indentation := self indentationAt: aNode start in: aSelector.
	newline := self newlineIn: aSelector.
	lines := (OCParser parseExpression: aString) formattedCode lines.
	self replace: aNode in: aSelector with: (String streamContents: [ :stream |
		 stream nextPutAll: lines first.
		 lines allButFirst do: [ :line |
			 stream
				 nextPutAll: newline;
				 nextPutAll: indentation;
				 nextPutAll: line ] ])
]

{ #category : 'editing' }
BslSourceEditor >> replaceFrom: aStart to: aStop in: aSelector with: aString [

	edits add: (BslSourceEdit selector: aSelector interval: (aStart to: aStop) text: aString)
]

{ #category : 'querying' }
BslSourceEditor >> requirementListsOf: aDeclarationNode [
	"The arguments of the requires: messages in the block of aDeclarationNode"

	| block |
	block := aDeclarationNode arguments last.
	block isBlock ifFalse: [ ^ #(  ) ].
	^ (block allChildren select: [ :each | each isMessage and: [ each selector = #requires: ] ]) collect: [ :each |
		  each arguments first ]
]

{ #category : 'initialization' }
BslSourceEditor >> setDocument: aDocument [

	document := aDocument.
	edits := OrderedCollection new.
	removals := OrderedCollection new.
	methodNodes := Dictionary new
]

{ #category : 'querying' }
BslSourceEditor >> sourceOf: aSelector [

	^ document sourceOf: aSelector
]

{ #category : 'querying' }
BslSourceEditor >> specName [
	"The name of the argument of the baseline method, usually spec"

	^ (self methodNodeOf: self baselineSelector) arguments first name
]

{ #category : 'private - text' }
BslSourceEditor >> textOf: aNode in: aSelector [

	^ (self sourceOf: aSelector) copyFrom: aNode start to: aNode stop
]
