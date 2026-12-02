"
I am the origin of a `BslBaselineDocument` read from a `BaselineOf` class installed in the image (`BslBaselineDocument class>>onClass:`). See `BslOrigin`.

Writing compiles the new sources into my class, each in the protocol of the method it replaces: a normal code change of the image, announced, recorded by Epicea and seen by Iceberg.

## Examples

```
BslClassOrigin instanceDefault
```

## Implementation Notes

- The source is logged in the changes file only when my class is the one the image knows by its name (`isInstalled`): a class built in another environment has no source there.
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

{ #category : 'saving' }
BslClassOrigin >> canSave [

	^ true
]

{ #category : 'private - saving' }
BslClassOrigin >> checkUnchanged: aChange [

	((baselineClass includesSelector: aChange selector) and: [
		 (baselineClass >> aChange selector) sourceCode lines = aChange oldSource lines ]) ifFalse: [
			BslCannotSave signal: ('{1}>>{2} changed since it was read: open the baseline again' format: {
				 baselineClass name.
				 aChange selector }) ]
]

{ #category : 'saving' }
BslClassOrigin >> description [

	^ 'the class ' , baselineClass name
]

{ #category : 'private - saving' }
BslClassOrigin >> isInstalled [
	"Whether my class is the one the image knows by its name: only its changes are logged in the changes file. A class of another environment has no source there"

	^ (self class environment at: baselineClass name ifAbsent: [ nil ]) == baselineClass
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

{ #category : 'saving' }
BslClassOrigin >> save: aCollectionOfChanges of: aDocument [
	"Compile the new sources into my class, in the protocols of the methods they replace, after checking that none of them changed since the document read them. Like any code change of the image, it is announced, and logged when my class is installed"

	aCollectionOfChanges do: [ :each | self checkUnchanged: each ].
	aCollectionOfChanges do: [ :each |
		baselineClass
			compile: each newSource
			classified: (baselineClass >> each selector) protocolName
			withStamp: DateAndTime now
			logSource: self isInstalled ]
]

{ #category : 'accessing' }
BslClassOrigin >> setBaselineClass: aClass [

	baselineClass := aClass
]
