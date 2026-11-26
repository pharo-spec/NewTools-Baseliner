"
I tell where a `BslBaselineDocument` was read from, and so where saving writes it back.

My subclasses are `BslClassOrigin` (a class installed in the image) and `BslTonelFileOrigin` (a Tonel `.class.st` file). A document given as text has no origin.

## Examples

```
BslOrigin instanceDefault
```

## Usage

Created by the instance creation messages of `BslBaselineDocument` (`onClass:`, `onTonelFile:`), kept by the document and answered by `BslBaselineDocument>>origin`. Instances are immutable.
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
