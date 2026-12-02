"
I test `BslReleasePlan` on trees read from a recorded access: the order of the steps (bottom-up), their texts, the pins, the root released or not, the notes, and the text of a plan.
"
Class {
	#name : 'BslReleasePlanTest',
	#superclass : 'BslReleaseTestCase',
	#category : 'NewTools-Baseliner-Release-Tests',
	#package : 'NewTools-Baseliner-Release-Tests'
}

{ #category : 'helpers' }
BslReleasePlanTest >> notes [

	^ tree plan notes asArray
]

{ #category : 'helpers' }
BslReleasePlanTest >> stepTexts [

	^ tree plan stepTexts asArray
]

{ #category : 'tests' }
BslReleasePlanTest >> testAChosenTagIsUsed [

	self clapOnCommander.
	self release: 'Clap'.
	tree tag: (tree nodeNamed: 'Clap') as: 'v2.0.0'.
	self assert: self stepTexts first equals: 'Clap: create version v2.0.0'
]

{ #category : 'tests' }
BslReleasePlanTest >> testAPinEditsEveryAliasOfTheProjectInTheParent [

	self clapNeedingRelease.
	tree := self treeDeclaring:
		        (self pin: 'Clap' at: 'v1.0.0')
		        , 'spec project: ''ClapCore'' with: [ spec className: ''BaselineOfClap''; repository: ''' , (self urlOf: 'Clap')
		        , ':v1.0.0'' ].'.
	self release: 'Clap'.
	self assert: (tree plan steps detect: [ :each | each isPin ]) repositories asArray equals: {
		('Clap' -> 'github://pharo-contributions/Clap:v1.0.1/src').
		('ClapCore' -> 'github://pharo-contributions/Clap:v1.0.1') }
]

{ #category : 'tests' }
BslReleasePlanTest >> testAPinNamesTheNewRepository [

	self clapOnCommander.
	self release: 'Clap'.
	self
		assert: (tree plan steps detect: [ :each | each isPin ]) repositories asArray
		equals: { ('Clap' -> 'github://pharo-contributions/Clap:v1.0.1/src') }
]

{ #category : 'tests' }
BslReleasePlanTest >> testAProjectWhoseParentIsNotReleasedIsNoted [

	self clapOnCommander.
	self release: 'Commander'.
	self assert: self stepTexts equals: #( 'Commander: create version v2.0.1' 'Commander: push version v2.0.1' ).
	self assert: self notes equals: #( 'Clap is not released: it keeps Commander at v2.0.0, not v2.0.1' )
]

{ #category : 'tests' }
BslReleasePlanTest >> testAReleasedProjectIsTaggedThenPinnedByTheRoot [

	self clapOnCommander.
	self release: 'Clap'.
	self
		assert: self stepTexts
		equals: #( 'Clap: create version v1.0.1' 'Clap: push version v1.0.1' 'Root: pin Clap to v1.0.1' 'Root: commit "Pin Clap to v1.0.1"' )
]

{ #category : 'tests' }
BslReleasePlanTest >> testAReleasedProjectKeepsTheTagOfADependencyNotReleased [

	self clapOnCommander.
	self release: 'Clap'.
	self assert: self notes equals: #( 'Clap keeps Commander at v2.0.0 (needs release: 1 commit after v2.0.0)' )
]

{ #category : 'tests' }
BslReleasePlanTest >> testDependenciesUpToDateAreNotNoted [

	self clapNeedingRelease.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	self release: 'Clap'.
	self assert: self notes isEmpty
]

{ #category : 'tests' }
BslReleasePlanTest >> testNothingSelectedGivesAnEmptyPlan [

	self clapOnCommander.
	self assert: tree plan isEmpty
]

{ #category : 'tests' }
BslReleasePlanTest >> testOneCommitPinsEveryProjectOfAParent [

	self clapNeedingRelease.
	self commanderNeedingRelease.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0') , (self pin: 'Commander' at: 'v2.0.0').
	self release: 'Clap'.
	self release: 'Commander'.
	self
		assert: (self stepTexts last: 2)
		equals: #( 'Root: pin Clap to v1.0.1, Commander to v2.0.1' 'Root: commit "Pin Clap to v1.0.1, Commander to v2.0.1"' )
]

{ #category : 'tests' }
BslReleasePlanTest >> testText [

	self clapNeedingRelease.
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0').
	self release: 'Clap'.
	self assert: tree plan text equals: ('Clap
  1. Create version v1.0.1
  2. Push version v1.0.1
Root
  3. Pin Clap to v1.0.1
  4. Commit "Pin Clap to v1.0.1"' copyReplaceAll: String lf with: String cr)
]

{ #category : 'tests' }
BslReleasePlanTest >> testTheProjectsAreReleasedBottomUp [

	self clapOnCommander.
	self release: 'Commander'.
	self release: 'Clap'.
	self
		assert: self stepTexts
		equals:
			#( 'Commander: create version v2.0.1' 'Commander: push version v2.0.1' 'Clap: pin Commander to v2.0.1' 'Clap: commit "Pin Commander to v2.0.1"'
			   'Clap: push' 'Clap: create version v1.0.1' 'Clap: push version v1.0.1' 'Root: pin Clap to v1.0.1' 'Root: commit "Pin Clap to v1.0.1"' )
]

{ #category : 'tests' }
BslReleasePlanTest >> testTheRootReleasedIsPushedAndTagged [

	self clapNeedingRelease.
	self
		project: 'Root'
		commits: #( 'First' 'Use Clap' )
		tags: { ('v1.0.0' -> 1) }
		declaring: (self pin: 'Clap' at: 'v1.0.0').
	tree := self treeOn: (BslBaselineDocument onTonelString: (self baselineOf: 'Root' declaring: (self pin: 'Clap' at: 'v1.0.0'))).
	self release: 'Clap'.
	self release: 'Root'.
	self
		assert: (self stepTexts allButFirst: 2)
		equals:
		#( 'Root: pin Clap to v1.0.1' 'Root: commit "Pin Clap to v1.0.1"' 'Root: push' 'Root: create version v1.0.1' 'Root: push version v1.0.1' )
]
