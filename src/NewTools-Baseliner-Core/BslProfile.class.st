"
I am a platform a baseline is read under: a name and the attributes its `for:do:` blocks are matched against (`#common`, `#pharo`, `#'pharo15.x'`, `#gemstone`...).

The baseline constructor applies the blocks whose attribute is in my attributes. `versionOf:` runs it under me, through a `BslProfileProject` that holds my attributes, so a baseline can be read as on another platform than the one of this image.

## Examples

```
BslProfile exampleThreeProfiles
```

## Design Rationale

- `current` takes the attributes Metacello gives this image (`MetacelloProject new attributes`); `pharoMajor:` builds the same list for another Pharo version; `platform:` gives a non-Pharo platform only its own attribute next to `#common`, since what such a platform adds cannot be known from Pharo.
- `forAttribute:` maps the attribute of a `for:do:` block to the profile that applies it: every `#pharoN...x` attribute of a major version gives the same profile.
- Two profiles are equal when they have the same attributes, whatever their name: the current platform equals the `pharoMajor:` profile of its own version.

## Usage

Created by the class side messages above, and by `BslBaselineDocument>>profiles`; used by `BslBaselineDocument>>versionFor:`. Instances are immutable values and can be shared.
"
Class {
	#name : 'BslProfile',
	#superclass : 'Object',
	#instVars : [
		'name',
		'attributes'
	],
	#category : 'NewTools-Baseliner-Core',
	#package : 'NewTools-Baseliner-Core'
}

{ #category : 'instance creation' }
BslProfile class >> current [
	"The platform of this image, with the attributes Metacello gives it"

	^ self named: 'pharo' , SystemVersion current major printString attributes: MetacelloProject new attributes
]

{ #category : 'examples' }
BslProfile class >> exampleThreeProfiles [
	"The current platform, an older Pharo and GemStone, each with the attributes its for:do: blocks are matched against"

	<example>
	^ ({
		   self instanceCurrent.
		   self instancePharo9.
		   self instanceGemstone } collect: [ :each | each name -> each attributes ]) inspect
]

{ #category : 'instance creation' }
BslProfile class >> forAttribute: aSymbol [
	"The profile under which the for:do: blocks of attribute aSymbol apply: the Pharo version for #'pharo9.x' or #'pharo9.0.x', the platform otherwise"

	(aSymbol matchesRegex: 'pharo\d+(\.\d+)*\.x') ifTrue: [ ^ self pharoMajor: ((aSymbol allButFirst: 5) copyUpTo: $.) asInteger ].
	^ self platform: aSymbol
]

{ #category : 'instances' }
BslProfile class >> instanceCurrent [

	<sampleInstance>
	^ self current
]

{ #category : 'instances' }
BslProfile class >> instanceGemstone [

	<sampleInstance>
	^ self platform: #gemstone
]

{ #category : 'instances' }
BslProfile class >> instancePharo9 [

	<sampleInstance>
	^ self pharoMajor: 9
]

{ #category : 'instance creation' }
BslProfile class >> named: aString attributes: aCollection [

	^ self new
		  setName: aString attributes: aCollection;
		  yourself
]

{ #category : 'instance creation' }
BslProfile class >> pharoMajor: anInteger [
	"A Pharo version, with the attributes Metacello gives an image of that version"

	| version |
	version := 'pharo' , anInteger printString.
	^ self named: version attributes: {
		  #common.
		  #squeakCommon.
		  #pharo.
		  (version , '.x') asSymbol.
		  (version , '.0.x') asSymbol }
]

{ #category : 'instance creation' }
BslProfile class >> platform: aSymbol [
	"A platform that is not Pharo (#gemstone, #squeak...): only its own attribute is added to #common"

	^ self named: aSymbol asString attributes: {
		  #common.
		  aSymbol }
]

{ #category : 'comparing' }
BslProfile >> = anObject [

	self == anObject ifTrue: [ ^ true ].
	self class = anObject class ifFalse: [ ^ false ].
	^ attributes = anObject attributes
]

{ #category : 'accessing' }
BslProfile >> attributes [

	^ attributes
]

{ #category : 'querying' }
BslProfile >> covers: aSymbol [
	"Whether the for:do: blocks of attribute aSymbol apply under me"

	^ attributes includes: aSymbol
]

{ #category : 'comparing' }
BslProfile >> hash [

	^ attributes hash
]

{ #category : 'accessing' }
BslProfile >> name [

	^ name
]

{ #category : 'printing' }
BslProfile >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		nextPutAll: name;
		nextPut: $)
]

{ #category : 'querying' }
BslProfile >> project [
	"A Metacello project that makes the baseline constructor apply the for:do: blocks of my attributes"

	^ BslProfileProject attributes: attributes
]

{ #category : 'accessing' }
BslProfile >> setName: aString attributes: aCollection [

	name := aString.
	attributes := aCollection asArray
]

{ #category : 'querying' }
BslProfile >> versionOf: aBaselineClass [
	"The version spec that the baseline method of aBaselineClass builds under me"

	^ (MetacelloBaselineConstructor on: aBaselineClass new project: self project) project version
]
