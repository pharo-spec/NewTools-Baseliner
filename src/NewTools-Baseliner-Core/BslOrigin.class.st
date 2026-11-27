"
I tell where a `BslBaselineDocument` was read from, and so where saving writes it back.

My subclasses are `BslClassOrigin` (a class installed in the image) and `BslTonelFileOrigin` (a Tonel `.class.st` file). A plain instance of mine stands for a document given as text: it comes from nowhere, so it cannot be saved (`canSave` answers false and `save:of:` signals `BslCannotSave`).

## Examples

```
BslOrigin instanceDefault
```

## Design Rationale

- Saving writes back only the methods that changed (`BslMethodChange`s), never the whole class or file: the other methods, the class comment and definition, and their layout stay as they are, so the commit that follows shows only the edit.
- Before writing anything, I check that each changed method is still, in my class or file, what the document read. When it is not (edited in the browser, the file changed on disk), I signal `BslCannotSave` and write nothing, rather than overwrite a change the document never saw.

## Usage

1. Created by the instance creation messages of `BslBaselineDocument` (`onClass:`, `onTonelFile:`, `onTonelString:`), kept by the document and answered by `BslBaselineDocument>>origin`.
2. Asked by the document for the repository it is read from (`repositoryDescription`, `repositoryPackageNames`).
3. Asked by `BslBaselineDocument>>save` to write its unsaved changes (`save:of:`); `StBaselinerPresenter` asks `canSave` to enable its Save button and `description` to say where it saves.

Instances are immutable.
"
Class {
	#name : 'BslOrigin',
	#superclass : 'Object',
	#category : 'NewTools-Baseliner-Core',
	#package : 'NewTools-Baseliner-Core'
}

{ #category : 'instances' }
BslOrigin class >> instanceDefault [

	<sampleInstance>
	^ BslClassOrigin baselineClass: BaselineOfMetacello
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

	^ nil
]

{ #category : 'saving' }
BslOrigin >> save: aCollectionOfChanges of: aDocument [
	"Write the BslMethodChanges of aDocument back where it was read from, all or none. Signals BslCannotSave when I cannot"

	BslCannotSave signal: 'The baseline was given as text: there is nowhere to save it'
]
