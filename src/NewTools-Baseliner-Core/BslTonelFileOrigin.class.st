"
I am the origin of a `BslBaselineDocument` read from a Tonel `.class.st` file (`BslBaselineDocument class>>onTonelFile:`). See `BslOrigin`.

## Examples

```
BslTonelFileOrigin instanceDefault
```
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

{ #category : 'accessing' }
BslTonelFileOrigin >> file [

	^ file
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

{ #category : 'accessing' }
BslTonelFileOrigin >> setFile: aFileReference [

	file := aFileReference
]
