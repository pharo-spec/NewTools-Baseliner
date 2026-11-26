"
I am the root of the checks of level 2: they compare a baseline with the code of its packages, as loaded in the image (`BslValidationContext>>code`).

They run only when the validator is given a package organizer (`BslValidator>>packageOrganizer:`), and only under the profile of this image: the code loaded is the one of this platform, the packages of other platforms are not there.

Each subclass shows its problem in its class comment on an edited baseline of the Baseliner itself, checked against the code of the Baseliner loaded in this image: `exampleProblem` runs it.

## Examples

```
BslCodeCheck exampleProblem
```

## Design Rationale

- The requirements of a package are its own `requires:` with the members of the groups it requires (`directRequirementsOf:in:`), and all that these require in turn (`allRequirementsOf:in:`). Requiring a group is a direct requirement of its members: that is what the author declared.
- Only packages of the baseline are compared: a package of another project or of Pharo is not a requirement the baseline can declare as a package.

## Usage

See `BslCheck`.

"
Class {
	#name : 'BslCodeCheck',
	#superclass : 'BslCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'private - demo' }
BslCodeCheck class >> demoDeclarations [

	^ BslRequirementCheck demoDeclarations
]

{ #category : 'private - demo' }
BslCodeCheck class >> demoReport [
	"What my check alone finds in an edited baseline of the Baseliner, against the code of the Baseliner loaded in this image"

	^ (BslValidator on: (BslBaselineDocument
		    onCommonDeclarations: self demoDeclarations
		    origin: (BslClassOrigin baselineClass: BaselineOfNewToolsBaseliner)))
		  checks: { self instanceCheck };
		  packageOrganizer: self packageOrganizer;
		  validate
]

{ #category : 'instances' }
BslCodeCheck class >> instanceCheck [
	"The receiver itself, or, from the abstract class, the check of the requirements"

	<sampleInstance>
	self isAbstract ifTrue: [ ^ BslRequirementCheck new ].
	^ self new
]

{ #category : 'testing' }
BslCodeCheck class >> isAbstract [

	^ self = BslCodeCheck
]

{ #category : 'private' }
BslCodeCheck >> add: aCollectionOfNames in: aValidationContext to: found visiting: visited [
	"Add the packages named in aCollectionOfNames to found, and the members of the groups named there"

	aCollectionOfNames do: [ :name |
		(visited includes: name) ifFalse: [
			visited add: name.
			(aValidationContext version packageNamed: name ifAbsent: [ nil ]) ifNotNil: [ :spec |
				spec isGroupSpec ifTrue: [
					self
						add: spec includes
						in: aValidationContext
						to: found
						visiting: visited ].
				spec isPackageSpec ifTrue: [ found add: name ] ] ] ]
]

{ #category : 'private' }
BslCodeCheck >> allRequirementsOf: aPackageSpec in: aValidationContext [
	"The names of the packages aPackageSpec requires, itself or through other packages"

	| found pending |
	found := OrderedCollection new.
	pending := OrderedCollection withAll: (self directRequirementsOf: aPackageSpec in: aValidationContext).
	[ pending isEmpty ] whileFalse: [
		| name |
		name := pending removeFirst.
		(found includes: name) ifFalse: [
			found add: name.
			pending addAll: (self directRequirementsOf: (aValidationContext version packageNamed: name) in: aValidationContext) ] ].
	^ found
]

{ #category : 'private' }
BslCodeCheck >> directRequirementsOf: aPackageSpec in: aValidationContext [
	"The names of the packages aPackageSpec requires itself: its requirements, with the members of the groups it requires"

	| found |
	found := OrderedCollection new.
	self
		add: aPackageSpec requires
		in: aValidationContext
		to: found
		visiting: Set new.
	^ found
]

{ #category : 'checking' }
BslCodeCheck >> level [

	^ 2
]

{ #category : 'private' }
BslCodeCheck >> packageSpecsOf: aValidationContext [
	"The packages the baseline declares under the profile and whose code is there"

	^ aValidationContext loadableSpecs select: [ :each |
		  each isPackageSpec and: [ aValidationContext code includesPackage: each name ] ]
]

{ #category : 'private' }
BslCodeCheck >> reasonsText: aCollectionOfReasons [
	"The first reason, and how many more there are"

	aCollectionOfReasons size = 1 ifTrue: [ ^ aCollectionOfReasons first ].
	^ '{1}, and {2} more' format: {
		  aCollectionOfReasons first.
		  (aCollectionOfReasons size - 1) }
]
