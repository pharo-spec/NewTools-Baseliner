"
I tell where a `BslBaselineDocument` was read from, and so where its changes are written.

My subclass `BslClassOrigin` stands for a `BaselineOf` class of the image, where the changes of a document are compiled. A plain instance of mine stands for a document given as text: it comes from nowhere, so nothing is written (`canSave` answers false, and the document keeps its changes); `repositoryPackageNames:` can still tell the packages of the repository it is said to be in.

## Examples

```
BslOrigin instanceDefault
```

## Design Rationale

- Writing touches only the methods that changed (`BslMethodChange`s), never the whole class: the other methods, the class comment and definition, and their layout stay as they are, so the commit that follows shows only the edit.
- Before writing anything, I check that each changed method is still, in my class, what the document read. When it is not (edited in the browser), I signal `BslCannotSave` and write nothing, rather than overwrite a change the document never saw.

## Usage

1. Created by the instance creation messages of `BslBaselineDocument` (`onClass:`, `onTonelString:`), kept by the document and answered by `BslBaselineDocument>>origin`.
2. Asked by the document for the repository it is read from (`repositoryDescription`, `repositoryPackageNames`).
3. Asked by `BslBaselineDocument>>apply:`, `applyAll:` and `undo` to write the methods they change (`save:of:`) when `canSave`; `StBaselinerPresenter` asks `canSave` to know whether Refresh can read the baseline again.

Instances are immutable.
"
Class {
	#name : 'BslOrigin',
	#superclass : 'Object',
	#instVars : [
		'repositoryPackageNames'
	],
	#category : 'NewTools-Baseliner-Core',
	#package : 'NewTools-Baseliner-Core'
}

{ #category : 'instances' }
BslOrigin class >> instanceDefault [

	<sampleInstance>
	^ BslClassOrigin baselineClass: BaselineOfMetacello
]

{ #category : 'instance creation' }
BslOrigin class >> repositoryPackageNames: aCollection [
	"The origin of a baseline given as text, said to be in a repository with the packages aCollection: it cannot be saved"

	^ self new
		  setRepositoryPackageNames: aCollection sorted;
		  yourself
]

{ #category : 'saving' }
BslOrigin >> canSave [
	"Whether a document read from me can be written back to me"

	^ false
]

{ #category : 'saving' }
BslOrigin >> description [
	"Where the baseline comes from, for the user"

	^ 'text'
]

{ #category : 'accessing' }
BslOrigin >> repositoryDescription [
	"The Metacello description of the repository the baseline is read from (tonel://...), answered to the baseline by packageRepositoryURLForSpec: while it is read. Nil when it is unknown"

	^ nil
]

{ #category : 'accessing' }
BslOrigin >> repositoryPackageNames [
	"The names of the packages of the repository the baseline is read from, the baselines included, or nil when it is unknown"

	^ repositoryPackageNames
]

{ #category : 'saving' }
BslOrigin >> save: aCollectionOfChanges of: aDocument [
	"Write the BslMethodChanges of aDocument back where it was read from, all or none. Signals BslCannotSave when I cannot"

	BslCannotSave signal: 'The baseline was given as text: there is nowhere to save it'
]

{ #category : 'initialization' }
BslOrigin >> setRepositoryPackageNames: aCollection [

	repositoryPackageNames := aCollection
]
