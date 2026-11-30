"
I am the requirements between the packages, projects and groups of a baseline under one profile, read the other way: from an element to the elements needing it. I answer which package made a baseline depend on a project.

`directRequirersOf:` answers the packages and projects naming an element in their `requires:`; `requirerChainsOf:` and `groupChainsOf:` answer every package, project or group needing it, directly or through others, each with the chain leading to it: `#( 'Generators-Tests' 'Generators' 'PolyMath' )`.

## Examples

```
BslRequirementGraph instanceWithProblems
```

## Design Rationale

- A group needs its members (`includes`), a package or a project the elements of its `requires:`: a package requiring a group needs, through it, what the group includes.
- Each element comes once, with its shortest chain (a breadth first walk back from the element), so a cycle of requirements ends and the direct requirers come first.
- I am read from the Metacello version spec of a profile (`onVersion:`), as the validator reads it: what is declared for other platforms is not mine.

## Usage

1. `StBaselinerPresenter>>requirementGraph` creates me for the profile it shows and keeps me until the profile or the document changes.
2. It lists my chains in the details of the selected element (`printRequirersOf:on:`), and shows the elements needing it in bold or italic in its tree (`requirerLengths`).
3. I do not change: a changed baseline gets a new graph.
"
Class {
	#name : 'BslRequirementGraph',
	#superclass : 'Object',
	#instVars : [
		'needs',
		'groups'
	],
	#category : 'NewTools-Baseliner-Core',
	#package : 'NewTools-Baseliner-Core'
}

{ #category : 'instances' }
BslRequirementGraph class >> instanceWithProblems [
	"The requirements of the baseline the Baseliner shows in its example with problems"

	<sampleInstance>
	| document |
	document := BslBaselineDocument instanceWithProblems.
	^ self onVersion: (document versionFor: document profiles first)
]

{ #category : 'instance creation' }
BslRequirementGraph class >> onSpecs: aCollectionOfSpecs [

	^ self new
		  setSpecs: aCollectionOfSpecs;
		  yourself
]

{ #category : 'instance creation' }
BslRequirementGraph class >> onVersion: aVersion [
	"The requirements between the packages, projects and groups aVersion (a Metacello version spec, of one profile) loads"

	^ self onSpecs: aVersion packagesSpec loadableSpecs
]

{ #category : 'private' }
BslRequirementGraph >> chainsTo: aName [
	"The shortest chain from each element needing aName to aName, walking the requirements back breadth first, so that each element is reached once, by its shortest chain, even in a cycle. Sorted by length, then by name"

	| chains queue |
	chains := Dictionary new.
	chains at: aName put: { aName }.
	queue := OrderedCollection with: aName.
	[ queue isNotEmpty ] whileTrue: [
		| current |
		current := queue removeFirst.
		(self needersOf: current) asArray sorted do: [ :each |
			(chains includesKey: each) ifFalse: [
				chains at: each put: ((chains at: current) copyWithFirst: each).
				queue addLast: each ] ] ].
	chains removeKey: aName.
	^ chains values asArray sorted: [ :a :b | a size < b size or: [ a size = b size and: [ a first <= b first ] ] ]
]

{ #category : 'querying' }
BslRequirementGraph >> directRequirersOf: aName [
	"The names of the packages and projects whose requires: names aName, sorted"

	^ ((self needersOf: aName) reject: [ :each | self isGroup: each ]) asArray sorted
]

{ #category : 'querying' }
BslRequirementGraph >> groupChainsOf: aName [
	"For each group loading aName, directly or through others, the shortest chain of names from it to aName: { 'full'. 'GraphGenerators'. 'Generators'. 'PolyMath' }"

	^ (self chainsTo: aName) select: [ :each | self isGroup: each first ]
]

{ #category : 'testing' }
BslRequirementGraph >> isGroup: aName [

	^ groups includes: aName
]

{ #category : 'private' }
BslRequirementGraph >> needersOf: aName [
	"The names of the elements whose requires: (or the members, for a group) name aName"

	^ needs keys select: [ :each | (needs at: each) includes: aName ]
]

{ #category : 'querying' }
BslRequirementGraph >> requirerChainsOf: aName [
	"For each package or project needing aName, directly or through others, the shortest chain of names from it to aName: { 'Generators-Tests'. 'Generators'. 'PolyMath' }. The direct requirers come first"

	^ (self chainsTo: aName) reject: [ :each | self isGroup: each first ]
]

{ #category : 'initialization' }
BslRequirementGraph >> setSpecs: aCollectionOfSpecs [

	needs := Dictionary new.
	groups := Set new.
	aCollectionOfSpecs do: [ :each |
		each isGroupSpec
			ifTrue: [
				groups add: each name.
				needs at: each name put: each includes asArray ]
			ifFalse: [ needs at: each name put: each requires asArray ] ]
]
