"
I am a version tag in the strict form `vMAJOR.MINOR.PATCH` (`v1.5.0`), the only form a project needs to be released by the Baseliner. I compare as versions do (`v1.10.0` comes after `v1.9.0`) and answer my `name` as git knows it.

## Examples

```
BslVersionTag instanceDefault
```

## Design Rationale

- Strict on purpose: `fromString:` answers nil for any other tag (`1.5.0`, `v1.5`, `v1.5.0-rc1`, a number with a leading zero), so that one rule tells which tags a release reads, and `highestIn:` ignores the others.
- Not `MetacelloSemanticVersionNumber`, which accepts more forms and orders pre-releases: a release in phase 2, through MVS, will follow its rules.

## Usage

Immutable value, created by `fromString:` or `major:minor:patch:`.
"
Class {
	#name : 'BslVersionTag',
	#superclass : 'Magnitude',
	#instVars : [
		'major',
		'minor',
		'patch'
	],
	#category : 'NewTools-Baseliner-Release',
	#package : 'NewTools-Baseliner-Release'
}

{ #category : 'instance creation' }
BslVersionTag class >> fromString: aString [
	"The version aString names when it is strictly vMAJOR.MINOR.PATCH (decimal numbers without leading zeros), nil for any other tag"

	| numbers |
	(aString isEmpty or: [ aString first ~= $v ]) ifTrue: [ ^ nil ].
	numbers := (aString allButFirst splitOn: $.) asArray.
	numbers size = 3 ifFalse: [ ^ nil ].
	(numbers allSatisfy: [ :each | self isNumberString: each ]) ifFalse: [ ^ nil ].
	^ self major: numbers first asNumber minor: numbers second asNumber patch: numbers third asNumber
]

{ #category : 'accessing' }
BslVersionTag class >> highestIn: tagNames [
	"The highest version among tagNames, ignoring the names that are not version tags; nil when none is"

	| versions |
	versions := tagNames collect: [ :each | self fromString: each ] thenReject: [ :each | each isNil ].
	^ versions ifEmpty: [ nil ] ifNotEmpty: [ versions max ]
]

{ #category : 'instances' }
BslVersionTag class >> instanceDefault [

	<sampleInstance>
	^ self major: 1 minor: 5 patch: 0
]

{ #category : 'testing' }
BslVersionTag class >> isNumberString: aString [
	"Whether aString is a decimal number as a version tag writes it: digits, and no leading zero"

	aString ifEmpty: [ ^ false ].
	(aString allSatisfy: [ :each | each isDigit ]) ifFalse: [ ^ false ].
	^ aString size = 1 or: [ aString first ~= $0 ]
]

{ #category : 'testing' }
BslVersionTag class >> isVersionTag: aString [

	^ (self fromString: aString) isNotNil
]

{ #category : 'instance creation' }
BslVersionTag class >> major: aMajor minor: aMinor patch: aPatch [

	^ self new setMajor: aMajor minor: aMinor patch: aPatch
]

{ #category : 'testing' }
BslVersionTag >> < aVersionTag [

	^ (self numbers with: aVersionTag numbers collect: [ :mine :other | mine - other ])
		  detect: [ :difference | difference ~= 0 ]
		  ifFound: [ :difference | difference < 0 ]
		  ifNone: [ false ]
]

{ #category : 'comparing' }
BslVersionTag >> = anObject [

	self == anObject ifTrue: [ ^ true ].
	self class = anObject class ifFalse: [ ^ false ].
	^ self numbers = anObject numbers
]

{ #category : 'comparing' }
BslVersionTag >> hash [

	^ self numbers hash
]

{ #category : 'accessing' }
BslVersionTag >> major [

	^ major
]

{ #category : 'accessing' }
BslVersionTag >> minor [

	^ minor
]

{ #category : 'accessing' }
BslVersionTag >> name [
	"The tag as git knows it"

	^ String streamContents: [ :stream |
		  stream
			  nextPut: $v;
			  print: major;
			  nextPut: $.;
			  print: minor;
			  nextPut: $.;
			  print: patch ]
]

{ #category : 'accessing' }
BslVersionTag >> numbers [

	^ {
		  major.
		  minor.
		  patch }
]

{ #category : 'accessing' }
BslVersionTag >> patch [

	^ patch
]

{ #category : 'printing' }
BslVersionTag >> printOn: aStream [

	aStream nextPutAll: self name
]

{ #category : 'initialization' }
BslVersionTag >> setMajor: aMajor minor: aMinor patch: aPatch [

	major := aMajor.
	minor := aMinor.
	patch := aPatch
]
