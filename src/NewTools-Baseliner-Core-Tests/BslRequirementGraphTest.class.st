"
I check `BslRequirementGraph`: who needs an element, directly, through packages or groups, and in a cycle.
"
Class {
	#name : 'BslRequirementGraphTest',
	#superclass : 'BslBaselineTestCase',
	#category : 'NewTools-Baseliner-Core-Tests',
	#package : 'NewTools-Baseliner-Core-Tests'
}

{ #category : 'helpers' }
BslRequirementGraphTest >> graph [
	"A project, a package requiring it, two packages requiring that one, a package not needing the project, and groups loading them"

	^ self graphOf: 'spec baseline: ''PolyMath'' with: [ spec repository: ''github://o/polymath:v1.0.0'' ].
		spec package: ''Graph''.
		spec package: ''Generators'' with: [ spec requires: #( ''Graph'' ''PolyMath'' ) ].
		spec package: ''Generators-Tests'' with: [ spec requires: #( ''Generators'' ) ].
		spec package: ''Generators-Examples'' with: [ spec requires: #( ''Generators'' ) ].
		spec group: ''Core'' with: #( ''Graph'' ).
		spec group: ''GraphGenerators'' with: #( ''Generators'' ).
		spec group: ''full'' with: #( ''Core'' ''GraphGenerators'' ).
		spec group: ''default'' with: #( ''Core'' )'
]

{ #category : 'helpers' }
BslRequirementGraphTest >> graphOf: aString [

	| document |
	document := self documentWithBaseline: aString.
	^ BslRequirementGraph onVersion: (document versionFor: document profiles first)
]

{ #category : 'tests' }
BslRequirementGraphTest >> testACycleOfRequirementsEnds [

	self
		assert: ((self graphOf: 'spec package: ''A'' with: [ spec requires: #( ''B'' ) ].
				spec package: ''B'' with: [ spec requires: #( ''A'' ) ]') requirerChainsOf: 'A')
		equals: #( #( 'B' 'A' ) )
]

{ #category : 'tests' }
BslRequirementGraphTest >> testARequirementThroughAGroupIsFollowed [

	self
		assert: ((self graphOf: 'spec baseline: ''P'' with: [ spec repository: ''github://o/p:v1.0.0'' ].
				spec group: ''Deps'' with: #( ''P'' ).
				spec package: ''A'' with: [ spec requires: #( ''Deps'' ) ]') requirerChainsOf: 'P')
		equals: #( #( 'A' 'Deps' 'P' ) )
]

{ #category : 'tests' }
BslRequirementGraphTest >> testAnElementNobodyNeedsHasNoRequirers [

	self assert: (self graph requirerChainsOf: 'Generators-Tests') isEmpty.
	self assert: (self graph groupChainsOf: 'Generators-Tests') isEmpty
]

{ #category : 'tests' }
BslRequirementGraphTest >> testTheDirectRequirersOfAProject [

	self assert: (self graph directRequirersOf: 'PolyMath') equals: #( 'Generators' )
]

{ #category : 'tests' }
BslRequirementGraphTest >> testTheGroupsLoadingAProjectComeWithTheirChains [

	self
		assert: (self graph groupChainsOf: 'PolyMath')
		equals: #( #( 'GraphGenerators' 'Generators' 'PolyMath' ) #( 'full' 'GraphGenerators' 'Generators' 'PolyMath' ) )
]

{ #category : 'tests' }
BslRequirementGraphTest >> testThePackagesRequiringAProjectComeWithTheirChains [

	self
		assert: (self graph requirerChainsOf: 'PolyMath')
		equals: #( #( 'Generators' 'PolyMath' ) #( 'Generators-Examples' 'Generators' 'PolyMath' )
			   #( 'Generators-Tests' 'Generators' 'PolyMath' ) )
]

{ #category : 'tests' }
BslRequirementGraphTest >> testTheRequirersOfAPackage [

	self assert: (self graph directRequirersOf: 'Generators') equals: #( 'Generators-Examples' 'Generators-Tests' )
]
