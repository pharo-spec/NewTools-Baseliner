"
I am the origin of a `BslBaselineDocument` read from a Tonel `.class.st` file (`BslBaselineDocument class>>onTonelFile:`). See `BslOrigin`.

Saving rewrites my file, replacing the text of each changed method and keeping the rest of the file byte for byte.

## Examples

```
BslTonelFileOrigin instanceDefault
```

## Implementation Notes

- The text of a method in the file is computed as the Tonel writer writes it (`TonelWriter>>splitMethodSource:into:`, from the class name to the closing bracket), in the line endings of the file; it must be found exactly once. The `{ #category : ... }` line before it is left as it is.
- Writing the whole class with the Tonel writer was not chosen: a file written by another version of the writer, or by hand, would change in places nobody edited.
"
Class {
	#name : 'BslTonelFileOrigin',
	#superclass : 'BslOrigin',
	#instVars : [
		'file'
	],
	#category : 'NewTools-Baseliner-Core',
	#package : 'NewTools-Baseliner-Core'
}

{ #category : 'instance creation' }
BslTonelFileOrigin class >> file: aFileReference [

	^ self new
		  setFile: aFileReference;
		  yourself
]

{ #category : 'instances' }
BslTonelFileOrigin class >> instanceDefault [

	<sampleInstance>
	^ self file: FileSystem memory root / 'BaselineOfFoo.class.st'
]

{ #category : 'saving' }
BslTonelFileOrigin >> canSave [

	^ true
]

{ #category : 'saving' }
BslTonelFileOrigin >> description [

	^ 'the file ' , file fullName
]

{ #category : 'accessing' }
BslTonelFileOrigin >> file [

	^ file
]

{ #category : 'private - saving' }
BslTonelFileOrigin >> lineEndingIn: aString [

	(aString includesSubstring: String crlf) ifTrue: [ ^ String crlf ].
	(aString includes: Character lf) ifTrue: [ ^ String lf ].
	^ String cr
]

{ #category : 'accessing' }
BslTonelFileOrigin >> repositoryDescription [
	"The source directory of the repository: the directory holding the package directory of my file"

	^ 'tonel://' , file parent parent fullName
]

{ #category : 'accessing' }
BslTonelFileOrigin >> repositoryPackageNames [
	"The Tonel packages beside the one of my file: the directories of the source directory holding a package.st file, and the package of my file"

	^ (file parent parent directories
		   select: [ :each | (each / 'package.st') exists or: [ each = file parent ] ]
		   thenCollect: [ :each | each basename ]) sorted
]

{ #category : 'saving' }
BslTonelFileOrigin >> save: aCollectionOfChanges of: aDocument [
	"Rewrite my file, replacing the text of each changed method by its new source as Tonel writes it and keeping the rest of the file as it is. Signals BslCannotSave, and writes nothing, when the text of a method is not found once in the file: it changed since the document read it"

	| contents newLine className |
	contents := file contents.
	newLine := self lineEndingIn: contents.
	className := aDocument baselineClassName.
	aCollectionOfChanges do: [ :each |
		| old |
		old := self
			       tonelTextOf: each selector
			       source: each oldSource
			       className: className
			       newLine: newLine.
		(contents allRangesOfSubstring: old) size = 1 ifFalse: [
			BslCannotSave signal: ('{1}>>{2} changed in {3} since it was read: open the baseline again' format: {
				 className.
				 each selector.
				 file basename }) ].
		contents := contents copyReplaceAll: old with: (self
			             tonelTextOf: each selector
			             source: each newSource
			             className: className
			             newLine: newLine) ].
	file ensureDelete.
	file writeStreamDo: [ :stream | stream nextPutAll: contents ]
]

{ #category : 'accessing' }
BslTonelFileOrigin >> setFile: aFileReference [

	file := aFileReference
]

{ #category : 'private - saving' }
BslTonelFileOrigin >> tonelTextOf: aSelector source: aString className: aSymbol newLine: aLineEnding [
	"The text of a method in a Tonel file, from its class name to its closing bracket, split by the Tonel writer"

	| definition |
	definition := MCMethodDefinition
		              className: aSymbol
		              classIsMeta: false
		              selector: aSelector
		              category: #baselines
		              timeStamp: nil
		              source: aString.
	TonelWriter new splitMethodSource: definition into: [ :declaration :body |
		^ (String new: aString size + 100 streamContents: [ :stream |
			   stream
				   nextPutAll: aSymbol;
				   nextPutAll: ' >> ';
				   nextPutAll: declaration;
				   nextPutAll: ' [';
				   nextPutAll: body;
				   nextPutAll: String lf;
				   nextPut: $] ]) withLineEndings: aLineEnding ]
]
