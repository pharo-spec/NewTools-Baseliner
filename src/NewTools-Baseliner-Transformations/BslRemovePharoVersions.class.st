"
I remove what a baseline declares for the Pharo versions older than the one kept: `spec for: #'pharo6.x' do: [ ... ]` goes entirely, and a list of attributes naming newer versions too loses only its older ones (`#( #'pharo7.x' #'pharo12.x' )` becomes `#( #'pharo12.x' )`), in every method of the baseline, at any depth. I refuse when the baseline declares nothing for an older version.

## Examples

```
BslRemovePharoVersions instancePharo12
```

## Design Rationale

- A version is compared by its major number only (`#'pharo12.x'`, `#'pharo1.4.x'`): Metacello attributes name a major version, and `#pharo` alone, `#common` or another platform such as `#gemstone` are always kept.
- Only literal attributes are read, as `BslBaselineDocument>>mentionedAttributes` reads them: a block whose attribute is computed is left as it is.
- The helper methods called from a removed block are not removed: the preview shows the change, and the user removes them if nothing else calls them.

## Usage

1. Created by the menu of every category of `StBaselinerPresenter` (`cleanPharoVersionsAction`), with `keeping:` and the version the user chooses among those the baseline mentions but the oldest (`versionsIn:`); previewed and applied as every `BslTransformation`.
"
Class {
	#name : 'BslRemovePharoVersions',
	#superclass : 'BslTransformation',
	#instVars : [
		'version'
	],
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslRemovePharoVersions class >> instancePharo12 [

	<sampleInstance>
	^ self keeping: #'pharo12.x'
]

{ #category : 'instance creation' }
BslRemovePharoVersions class >> keeping: aPharoAttribute [
	"Remove what the baseline declares for the Pharo versions older than aPharoAttribute, such as #'pharo12.x'"

	^ self new setVersion: aPharoAttribute
]

{ #category : 'querying' }
BslRemovePharoVersions class >> majorOf: anAttribute [
	"The major version number of a Pharo attribute such as #'pharo12.x' or #'pharo1.4.x'; nil for any other attribute, #pharo included"

	| digits |
	(anAttribute isString and: [ anAttribute beginsWith: 'pharo' ]) ifFalse: [ ^ nil ].
	digits := (anAttribute allButFirst: 'pharo' size) copyUpTo: $..
	(digits isNotEmpty and: [ digits allSatisfy: [ :each | each isDigit ] ]) ifFalse: [ ^ nil ].
	^ digits asNumber
]

{ #category : 'querying' }
BslRemovePharoVersions class >> versionsIn: aDocument [
	"The Pharo versions the for: blocks of aDocument mention, the oldest first"

	^ (aDocument mentionedAttributes select: [ :each | (self majorOf: each) isNotNil ]) asArray sort: [ :a :b |
		  (self majorOf: a) < (self majorOf: b) or: [ (self majorOf: a) = (self majorOf: b) and: [ a <= b ] ] ]
]

{ #category : 'private' }
BslRemovePharoVersions >> attributesOf: aForMessage [
	"The attributes of aForMessage: its literal symbol, or the symbols of its literal array"

	| value |
	value := aForMessage arguments first value.
	^ value isSymbol
		  ifTrue: [ { value } ]
		  ifFalse: [ value asArray ]
]

{ #category : 'preconditions' }
BslRemovePharoVersions >> checkPreconditionsIn: aSourceEditor [

	(self forMessagesIn: aSourceEditor) ifEmpty: [
		self refuse: ('The baseline declares nothing for a Pharo version older than {1}' format: { version }) ]
]

{ #category : 'printing' }
BslRemovePharoVersions >> description [

	^ 'Remove what is declared for the Pharo versions older than ' , version
]

{ #category : 'editing' }
BslRemovePharoVersions >> editWith: aSourceEditor [
	"Remove a for:do: naming only older versions; from a list naming newer ones too, remove only the older versions"

	(self forMessagesIn: aSourceEditor) do: [ :each |
		| message attributes |
		message := each value.
		attributes := self attributesOf: message.
		(attributes allSatisfy: [ :attribute | self isOlder: attribute ])
			ifTrue: [ aSourceEditor removeMessage: message in: each key ]
			ifFalse: [
				(attributes select: [ :attribute | self isOlder: attribute ]) do: [ :attribute |
					aSourceEditor remove: attribute asString fromList: message arguments first in: each key ] ] ]
]

{ #category : 'private' }
BslRemovePharoVersions >> forMessagesIn: aSourceEditor [
	"Associations from a selector to each for:do: message of its method naming a Pharo version older than the one kept, at any depth"

	^ aSourceEditor declarationMethods flatCollect: [ :selector |
		  (aSourceEditor methodNodeOf: selector) allChildren
			  select: [ :each |
				  each isMessage and: [
					  each selector = #for:do: and: [
						  each arguments first isLiteralNode and: [ (self attributesOf: each) anySatisfy: [ :attribute | self isOlder: attribute ] ] ] ] ]
			  thenCollect: [ :each | selector -> each ] ]
]

{ #category : 'private' }
BslRemovePharoVersions >> isOlder: anAttribute [
	"Whether anAttribute is a Pharo version older than the one kept"

	^ (self class majorOf: anAttribute) ifNil: [ false ] ifNotNil: [ :major | major < (self class majorOf: version) ]
]

{ #category : 'initialization' }
BslRemovePharoVersions >> setVersion: aPharoAttribute [

	version := aPharoAttribute asSymbol
]

{ #category : 'accessing' }
BslRemovePharoVersions >> version [

	^ version
]
