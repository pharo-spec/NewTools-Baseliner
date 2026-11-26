"
I am the origin of a `BslBaselineDocument` read from a `BaselineOf` class installed in the image (`BslBaselineDocument class>>onClass:`). See `BslOrigin`.

## Examples

```
BslClassOrigin instanceDefault
```
"
Class {
	#name : 'BslClassOrigin',
	#superclass : 'BslOrigin',
	#instVars : [
		'baselineClass'
	],
	#category : 'NewTools-Baseliner-Core',
	#package : 'NewTools-Baseliner-Core'
}

{ #category : 'instance creation' }
BslClassOrigin class >> baselineClass: aClass [

	^ self new
		  setBaselineClass: aClass;
		  yourself
]

{ #category : 'instances' }
BslClassOrigin class >> instanceDefault [

	<sampleInstance>
	^ self baselineClass: BaselineOfMetacello
]

{ #category : 'accessing' }
BslClassOrigin >> baselineClass [

	^ baselineClass
]

{ #category : 'accessing' }
BslClassOrigin >> repositoryDescription [
	"The source directory of the Iceberg repository holding the package of my class, or nil when none does or when it has no clone on disk"

	| repository |
	repository := IceRepository registeredRepositoryIncludingPackage: baselineClass package.
	(repository isNil or: [ repository location isNil ]) ifTrue: [ ^ nil ].
	^ 'tonel://' , (repository location / repository subdirectory) fullName
]

{ #category : 'accessing' }
BslClassOrigin >> repositoryPackageNames [
	"The packages Iceberg knows in the repository of my class, or nil when no repository holds it"

	^ (IceRepository registeredRepositoryIncludingPackage: baselineClass package) ifNotNil: [ :repository |
		  (repository workingCopy packageNames collect: [ :each | each asString ]) sorted ]
]

{ #category : 'accessing' }
BslClassOrigin >> setBaselineClass: aClass [

	baselineClass := aClass
]
