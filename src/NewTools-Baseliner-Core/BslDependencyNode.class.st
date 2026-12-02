"
I am one project in the tree of the dependencies of a baseline: the project, the projects above me, and the projects my own baseline declares, which are my children.

I read the baseline of my project from the `BaselineOf<name>` class of an environment (the image, `Smalltalk globals`), never from a clone or a tag: the hypothesis is that the dependencies are loaded. My `state` says whether my children can be shown: `#loaded`, or else `#notLoaded` (no such class), `#unreadable` (Metacello cannot read it under my profile) or `#cycle` (my project is already above me); `stateDescription` and `stateExplanation` say it to people.

## Examples

```
BslDependencyNode exampleTreeOfPharo
```

## Design Rationale

- A pure tree: a project reached by several paths is a node under each parent, each reading the same baseline class. A cycle is cut where the project comes back, so the tree is finite.
- I am lazy: my state and my children are computed the first time they are asked, then kept, so a tree shows only what is opened.
- The environment is given, not `Smalltalk`, so that tests read baseline classes built in a private environment.

## Usage

1. `StBaselinerPresenter>>dependencyNodeOf:` creates one per project of the baseline it shows (`spec:ancestors:environment:profile:`, the baseline as ancestor) when ""Dependents"" is checked; `named:environment:profile:` creates the root of a project.
2. The presenter shows my `children` under the project, my `name`, my `spec` (my declaration in the baseline of my parent) and my `stateDescription`, and browses my `baselineClass`.
3. I am dropped with my tree when the profile or the document changes.

## Invariants and Assumptions

- I read the baseline classes as they are in the environment at the time of my first question: a baseline loaded or changed later is not seen until a new tree is made.
"
Class {
	#name : 'BslDependencyNode',
	#superclass : 'Object',
	#instVars : [
		'spec',
		'ancestors',
		'environment',
		'profile',
		'version',
		'state',
		'children',
		'name'
	],
	#category : 'NewTools-Baseliner-Core',
	#package : 'NewTools-Baseliner-Core'
}

{ #category : 'examples' }
BslDependencyNode class >> exampleTreeOfPharo [

	<example>
	^ (self instanceOfPharo children collect: [ :each | each name -> (each children collect: [ :child | child name ]) ]) inspect
]

{ #category : 'instances' }
BslDependencyNode class >> instanceOfPharo [

	<sampleInstance>
	^ self named: 'Pharo' environment: self environment profile: BslProfile current
]

{ #category : 'instance creation' }
BslDependencyNode class >> named: aProjectName environment: anEnvironment profile: aProfile [
	"The root of the dependency tree of the project aProjectName, read from the baseline classes of anEnvironment under aProfile"

	^ self new
		  setName: aProjectName spec: nil ancestors: #(  );
		  setEnvironment: anEnvironment profile: aProfile;
		  yourself
]

{ #category : 'instance creation' }
BslDependencyNode class >> spec: aProjectSpec ancestors: aCollectionOfNames environment: anEnvironment profile: aProfile [
	"The node of the project declared by aProjectSpec, reached from the projects named aCollectionOfNames, the root first"

	^ self new
		  setName: aProjectSpec name spec: aProjectSpec ancestors: aCollectionOfNames asArray;
		  setEnvironment: anEnvironment profile: aProfile;
		  yourself
]

{ #category : 'accessing' }
BslDependencyNode >> ancestors [
	"The names of the projects from the root to my parent"

	^ ancestors
]

{ #category : 'accessing' }
BslDependencyNode >> baselineClass [
	"The BaselineOf class of my project in my environment (baselineClassName), nil when it has none: the project is not loaded"

	^ environment
		  at: self baselineClassName asSymbol
		  ifPresent: [ :aClass | (aClass isClass and: [ aClass inheritsFrom: BaselineOf ]) ifTrue: [ aClass ] ]
]

{ #category : 'accessing' }
BslDependencyNode >> baselineClassName [
	"The name of the BaselineOf class my project loads: the className of my spec, which Metacello resolves for a copy (project:copyFrom:with:) and a project:with:, BaselineOf<name> without spec"

	| className |
	className := spec ifNotNil: [
		             (spec respondsTo: #referencedSpec)
			             ifTrue: [ spec referencedSpec className ]
			             ifFalse: [ spec className ] ].
	^ className ifNil: [ 'BaselineOf' , name ]
]

{ #category : 'accessing' }
BslDependencyNode >> children [
	"The nodes of the projects my baseline declares; none when it cannot be read or my project closes a cycle"

	^ children ifNil: [
		  children := self state = #loaded
			              ifTrue: [
				              (version packagesSpec loadableSpecs select: [ :each | each isProjectReferenceSpec ]) asArray collect: [ :each |
					              self class
						              spec: each
						              ancestors: ancestors , { name }
						              environment: environment
						              profile: profile ] ]
			              ifFalse: [ #(  ) ] ]
]

{ #category : 'private' }
BslDependencyNode >> computeState [

	(ancestors includes: name) ifTrue: [ ^ #cycle ].
	self baselineClass ifNil: [ ^ #notLoaded ].
	version := [ (BslBaselineDocument onClass: self baselineClass) versionFor: profile ]
		           on: Error
		           do: [ nil ].
	^ version ifNil: [ #unreadable ] ifNotNil: [ #loaded ]
]

{ #category : 'accessing' }
BslDependencyNode >> name [

	^ name
]

{ #category : 'printing' }
BslDependencyNode >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		nextPutAll: name;
		nextPut: $)
]

{ #category : 'initialization' }
BslDependencyNode >> setEnvironment: anEnvironment profile: aProfile [

	environment := anEnvironment.
	profile := aProfile
]

{ #category : 'initialization' }
BslDependencyNode >> setName: aProjectName spec: aProjectSpec ancestors: anArray [

	name := aProjectName.
	spec := aProjectSpec.
	ancestors := anArray
]

{ #category : 'accessing' }
BslDependencyNode >> spec [
	"The declaration of my project in the baseline of my parent, nil for the root"

	^ spec
]

{ #category : 'accessing' }
BslDependencyNode >> state [
	"#cycle when my project is already one of my ancestors, #notLoaded when it has no baseline class, #unreadable when Metacello cannot read that baseline under my profile, #loaded otherwise"

	^ state ifNil: [ state := self computeState ]
]

{ #category : 'accessing' }
BslDependencyNode >> stateDescription [
	"What to show beside my name when my children cannot be shown, nil when they can"

	^ {
		  (#cycle -> 'cycle').
		  (#notLoaded -> 'not loaded').
		  (#unreadable -> 'no readable baseline') } asDictionary at: self state ifAbsent: [ nil ]
]

{ #category : 'accessing' }
BslDependencyNode >> stateExplanation [
	"Why my children cannot be shown, in a sentence; nil when they can"

	| currentState |
	currentState := self state.
	currentState = #notLoaded ifTrue: [ ^ 'not loaded: the image has no BaselineOf' , name ].
	currentState = #unreadable ifTrue: [
		^ 'no readable baseline: Metacello cannot read BaselineOf{1} under {2}' format: {
			  name.
			  profile name } ].
	currentState = #cycle ifTrue: [
		^ 'cycle: {1} is already above, in {2}' format: {
			  name.
			  (' > ' join: ancestors) } ].
	^ nil
]
