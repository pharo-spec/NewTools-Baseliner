"
I check how `BslDependencyNode` reads the tree of the dependencies of a project from the baseline classes of an environment.

My baselines are classes built in a private environment (`BslBaselineTestCase>>newBaselineEnvironment`, never installed): App declares Lib, Gone (no baseline class: not loaded) and Broken (a baseline Metacello cannot read); Lib declares App back (a cycle) and Util.
"
Class {
	#name : 'BslDependencyNodeTest',
	#superclass : 'BslBaselineTestCase',
	#instVars : [
		'environment'
	],
	#category : 'NewTools-Baseliner-Core-Tests',
	#package : 'NewTools-Baseliner-Core-Tests'
}

{ #category : 'helpers' }
BslDependencyNodeTest >> childNamed: aName of: aNode [

	^ aNode children detect: [ :each | each name = aName ]
]

{ #category : 'helpers' }
BslDependencyNodeTest >> rootNamed: aName [

	^ BslDependencyNode named: aName environment: environment profile: BslProfile current
]

{ #category : 'running' }
BslDependencyNodeTest >> setUp [

	super setUp.
	environment := self newBaselineEnvironment.
	self
		baseline: 'App'
		declaring:
		'spec baseline: ''Lib'' with: [ spec repository: ''github://o/lib:v1.0.0/src'' ]. spec baseline: ''Gone'' with: [ spec repository: ''github://o/gone:v1.0.0/src'' ]. spec baseline: ''Broken'' with: [ spec repository: ''github://o/broken:v1.0.0/src'' ]'
		in: environment.
	self
		baseline: 'Lib'
		declaring:
		'spec baseline: ''App'' with: [ spec repository: ''github://o/app:v1.0.0/src'' ]. spec baseline: ''Util'' with: [ spec repository: ''github://o/util:v1.0.0/src'' ]'
		in: environment.
	self baseline: 'Util' declaring: 'spec package: ''Util-Core''' in: environment.
	self baseline: 'Broken' declaring: 'spec package: ''X''. spec group: ''X'' with: #( ''A'' )' in: environment
]

{ #category : 'tests' }
BslDependencyNodeTest >> testABaselineMetacelloCannotReadIsUnreadable [

	self assert: (self childNamed: 'Broken' of: (self rootNamed: 'App')) state equals: #unreadable
]

{ #category : 'tests' }
BslDependencyNodeTest >> testACycleHasNoChildren [

	self assert: (self childNamed: 'App' of: (self childNamed: 'Lib' of: (self rootNamed: 'App'))) children isEmpty
]

{ #category : 'tests' }
BslDependencyNodeTest >> testALoadedProjectHasNoExplanation [

	self assert: (self childNamed: 'Lib' of: (self rootNamed: 'App')) stateExplanation isNil
]

{ #category : 'tests' }
BslDependencyNodeTest >> testAProjectAlreadyOnThePathIsACycle [

	self assert: (self childNamed: 'App' of: (self childNamed: 'Lib' of: (self rootNamed: 'App'))) state equals: #cycle
]

{ #category : 'tests' }
BslDependencyNodeTest >> testAProjectNotLoadedHasNoChildren [

	self assert: (self childNamed: 'Gone' of: (self rootNamed: 'App')) children isEmpty
]

{ #category : 'tests' }
BslDependencyNodeTest >> testAProjectWithABaselineInTheImageIsLoaded [

	self assert: (self childNamed: 'Lib' of: (self rootNamed: 'App')) state equals: #loaded
]

{ #category : 'tests' }
BslDependencyNodeTest >> testAProjectWithoutBaselineInTheImageIsNotLoaded [

	self assert: (self childNamed: 'Gone' of: (self rootNamed: 'App')) state equals: #notLoaded
]

{ #category : 'tests' }
BslDependencyNodeTest >> testAnUnreadableBaselineHasNoChildren [

	self assert: (self childNamed: 'Broken' of: (self rootNamed: 'App')) children isEmpty
]

{ #category : 'tests' }
BslDependencyNodeTest >> testTheChildrenAreTheProjectsOfTheBaselineLoaded [

	self assert: ((self rootNamed: 'App') children collect: [ :each | each name ] as: Array) equals: #( 'Lib' 'Gone' 'Broken' )
]

{ #category : 'tests' }
BslDependencyNodeTest >> testTheChildrenOfAChildAreTheProjectsOfItsBaseline [

	self
		assert: ((self childNamed: 'Lib' of: (self rootNamed: 'App')) children collect: [ :each | each name ] as: Array)
		equals: #( 'App' 'Util' )
]

{ #category : 'tests' }
BslDependencyNodeTest >> testTheExplanationOfACycle [

	self
		assert: (self childNamed: 'App' of: (self childNamed: 'Lib' of: (self rootNamed: 'App'))) stateExplanation
		equals: 'cycle: App is already above, in App > Lib'
]

{ #category : 'tests' }
BslDependencyNodeTest >> testTheExplanationOfANotLoadedProject [

	self
		assert: (self childNamed: 'Gone' of: (self rootNamed: 'App')) stateExplanation
		equals: 'not loaded: the image has no BaselineOfGone'
]

{ #category : 'tests' }
BslDependencyNodeTest >> testTheExplanationOfAnUnreadableBaseline [

	self assert: ((self childNamed: 'Broken' of: (self rootNamed: 'App')) stateExplanation beginsWith:
		 'no readable baseline: Metacello cannot read BaselineOfBroken under ')
]

{ #category : 'tests' }
BslDependencyNodeTest >> testTheSpecOfAChildIsItsDeclarationInItsParent [

	self
		assert: (self childNamed: 'Lib' of: (self rootNamed: 'App')) spec referencedSpec repositoryDescriptions asArray
		equals: #( 'github://o/lib:v1.0.0/src' )
]

{ #category : 'tests' }
BslDependencyNodeTest >> testTheStateDescriptions [

	| app |
	app := self rootNamed: 'App'.
	self
		assert: (app children collect: [ :each | each stateDescription ] as: Array)
		equals: #( nil 'not loaded' 'no readable baseline' )
]
