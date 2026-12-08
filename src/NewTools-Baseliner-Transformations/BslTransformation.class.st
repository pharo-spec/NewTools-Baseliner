"
I am an edit of a baseline: add, remove or rename a package, a group or a project, change requirements or group members, set what a project loads or where it comes from, remove obsolete Metacello messages. My subclasses each make one kind of edit.

`changesIn:` answers what I would change in the methods of a `BslBaselineDocument` (`BslMethodChange`s, the source before and after) without changing it, and `BslBaselineDocument>>apply:` makes those changes and keeps me in its history so that `undo` takes me back. I refuse, with a `BslTransformationRefused` saying why, when I do not apply: an element that is not declared, a name already taken, a list that is computed.

## Examples

```
BslTransformation exampleChanges.
BslTransformation exampleApplyAndUndo
```

## Design Rationale

- I edit the source, never a version spec: a version spec is resolved for one platform and has lost the other `for:` blocks, the helper methods, the comments and the layout. The baseline is never regenerated from a model.
- I change the text only where needed, at positions given by the parse tree (`BslSourceEditor`), instead of rewriting and reformatting the parse tree: the rest of each method stays as its author wrote it, so the diff shows only the edit.
- A change or a removal edits every place where the element is declared (the `baseline:` method and its helpers, every `for:` block); an addition goes into the block of one attribute, `#common` by default, created when missing.
- I am a value: I hold names, not nodes or positions, so I can be offered by a finding, shown in a menu, previewed, applied and kept in a history, on a document that changes in between.

## Usage

1. Created by the checks of the validator, as the fixes of their findings (`BslFinding>>addFix:` in `BslUndeclaredNameCheck`, `BslEmptyGroupCheck`, `BslObsoleteMetacelloApiCheck`, `BslRequirementCheck`, `BslUnusedRequirementCheck`, `BslMissingPackageCheck`, `BslUnusedPackageOnDiskCheck`), and by the menus of `StBaselinerPresenter>>actionsFor:`, with the class-side constructors of my subclasses.
2. Previewed by `StBaselinerChangesPresenter>>transformation:document:` (`changesIn:`), applied by `BslBaselineDocument>>apply:`, described by `description`.
3. Subclasses implement `editWith:` (record their edits in a `BslSourceEditor`), `checkPreconditionsIn:` (refuse with `refuse:`) and `description`.

Instances are immutable once created.
"
Class {
	#name : 'BslTransformation',
	#superclass : 'Object',
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'examples' }
BslTransformation class >> exampleApplyAndUndo [
	"The demo baseline after one transformation, then after undo: the transformation is kept in the history of the document until undone"

	<example>
	| document after |
	document := BslBaselineDocument instanceWithProblems.
	document apply: BslAddRequirement instanceUiRequiresModel.
	after := document sourceOf: #baseline:.
	document undo.
	^ {
		  after.
		  (document sourceOf: #baseline:) } inspect
]

{ #category : 'examples' }
BslTransformation class >> exampleChanges [
	"The change of the demo baseline when Demo-UI requires Demo-Model: its baseline method before and after, without applying it"

	<example>
	^ (BslAddRequirement instanceUiRequiresModel changesIn: BslBaselineDocument instanceWithProblems) inspect
]

{ #category : 'testing' }
BslTransformation class >> isAbstract [

	^ #( #BslTransformation #BslAddElement #BslRemoveElement #BslMemberTransformation #BslAddMember #BslRemoveMember #BslProjectPropertyTransformation )
		  includes: self name
]

{ #category : 'applying' }
BslTransformation >> changesIn: aDocument [
	"The changes I would make to the methods of aDocument, as BslMethodChanges, without making them. BslBaselineDocument>>apply: makes them. Signals BslTransformationRefused, saying why, when I do not apply to aDocument"

	| editor |
	editor := BslSourceEditor on: aDocument.
	self checkPreconditionsIn: editor.
	self editWith: editor.
	^ editor changes
]

{ #category : 'applying' }
BslTransformation >> checkPreconditionsIn: aSourceEditor [
	"Refuse when I do not apply to the document of aSourceEditor"

	
]

{ #category : 'printing' }
BslTransformation >> description [
	"What I do, in a sentence for a menu or a history"

	self subclassResponsibility
]

{ #category : 'applying' }
BslTransformation >> editWith: aSourceEditor [
	"Record my edits in aSourceEditor"

	self subclassResponsibility
]

{ #category : 'private' }
BslTransformation >> forText: anAttribute [
	"How anAttribute shows in a description: nothing for #common"

	^ anAttribute = #common
		  ifTrue: [ '' ]
		  ifFalse: [ ' for ' , anAttribute storeString ]
]

{ #category : 'printing' }
BslTransformation >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		nextPutAll: self description;
		nextPut: $)
]

{ #category : 'private' }
BslTransformation >> refuse: aString [

	BslTransformationRefused signal: aString
]
