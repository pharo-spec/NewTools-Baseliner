"
I report packages that require, and groups that include, each other in a loop (error `#requirementCycle`). Metacello reads such a baseline but cannot order the packages to load them.

Each cycle is reported once, starting at its smallest name, on that name.

See `BslCheck` for how checks are run.

## Implementation Notes

- My slots hold the graph and the state of the depth-first walk during one `check:` only.

"
Class {
	#name : 'BslRequirementCycleCheck',
	#superclass : 'BslCheck',
	#instVars : [
		'graph',
		'path',
		'done',
		'cycles'
	],
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'checking' }
BslRequirementCycleCheck >> addCycle: aCollection [
	"Add aCollection, rotated to start at its smallest name, unless it is already there"

	| start cycle |
	start := aCollection indexOf: (aCollection detectMin: [ :each | each ]).
	cycle := (aCollection allButFirst: start - 1) , (aCollection first: start - 1).
	(cycles includes: cycle) ifFalse: [ cycles add: cycle ]
]

{ #category : 'checking' }
BslRequirementCycleCheck >> check: aValidationContext [
	"Packages requiring, and groups including, each other in a loop: Metacello cannot order them"

	graph := (aValidationContext loadableSpecs collect: [ :spec | spec name -> (self namesUsedBy: spec) ]) asDictionary.
	path := OrderedCollection new.
	done := Set new.
	cycles := OrderedCollection new.
	graph keys sorted do: [ :each | self visit: each ].
	aValidationContext addAll: (cycles collect: [ :cycle |
		 BslFinding
			 errorKind: #requirementCycle
			 subject: cycle first
			 text: ('Requirement cycle: {1}' format: { (' -> ' join: cycle , { cycle first }) }) ])
]

{ #category : 'checking' }
BslRequirementCycleCheck >> visit: aName [
	"Depth first: a name already on the path closes a cycle"

	(path includes: aName) ifTrue: [ ^ self addCycle: (path copyFrom: (path indexOf: aName) to: path size) ].
	(done includes: aName) ifTrue: [ ^ self ].
	path addLast: aName.
	(graph at: aName) select: [ :each | graph includesKey: each ] thenDo: [ :each | self visit: each ].
	path removeLast.
	done add: aName
]
