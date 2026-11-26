"
I test the transformations of packages and of their requirements, including where the text goes in cascades, inline blocks and `for:` blocks, and the cases they refuse.
"
Class {
	#name : 'BslPackageTransformationTest',
	#superclass : 'BslTransformationTestCase',
	#category : 'NewTools-Baseliner-Transformations-Tests',
	#package : 'NewTools-Baseliner-Transformations-Tests'
}

{ #category : 'tests - errors' }
BslPackageTransformationTest >> testARefusedTransformationLeavesTheSource [

	| original |
	original := self baselineSource.
	[ document apply: (BslRemovePackage name: 'Model') ]
		on: BslTransformationRefused
		do: [ :error | error return: nil ].
	self assert: self baselineSource equals: original
]

{ #category : 'tests - add' }
BslPackageTransformationTest >> testAddPackage [

	self assert: (BslAddPackage name: 'Model') gives: self fixtureLines allButLast , #( '	group: ''default'' with: #( ''Base'' ''UI'' ).' 'spec package: ''Model''' )
]

{ #category : 'tests - add' }
BslPackageTransformationTest >> testAddPackageForAnAttributeWithABlockAddsItThere [

	document := BslBaselineDocument onMethods: { 'baseline: spec

	<baseline>
	spec for: #common do: [ spec package: ''Core'' ].
	spec for: #gemstone do: [ spec package: ''Core-GemStone'' ]' }.
	document apply: ((BslAddPackage name: 'GemStone-UI') attribute: #gemstone).
	self assert: self baselineSource equals: 'baseline: spec

	<baseline>
	spec for: #common do: [ spec package: ''Core'' ].
	spec for: #gemstone do: [ spec package: ''Core-GemStone''. spec package: ''GemStone-UI'' ]'
]

{ #category : 'tests - add' }
BslPackageTransformationTest >> testAddPackageForAnAttributeWithoutBlockCreatesTheBlock [

	document apply: ((BslAddPackage name: 'Pharo-Only') attribute: #'pharo15.x').
	self assert: self baselineSource equals: (self sourceDeclaring: self fixtureLines) , '.
	spec for: #''pharo15.x'' do: [
		spec package: ''Pharo-Only'' ]'
]

{ #category : 'tests - add' }
BslPackageTransformationTest >> testAddPackageInAnEmptyBlock [

	document := BslBaselineDocument onMethods: { 'baseline: spec

	<baseline>
	spec for: #common do: [ ]' }.
	document apply: (BslAddPackage name: 'UI').
	self assert: self baselineSource equals: 'baseline: spec

	<baseline>
	spec for: #common do: [ spec package: ''UI'' ]'
]

{ #category : 'tests - add' }
BslPackageTransformationTest >> testAddPackageReadsTheNewSource [

	document apply: (BslAddPackage name: 'Model').
	self assert: ((document versionFor: BslProfile current) packageNamed: 'Model' ifAbsent: [ nil ]) isNotNil
]

{ #category : 'tests - add' }
BslPackageTransformationTest >> testAddPackageWithRequirements [

	self
		assert: (BslAddPackage name: 'Model' requires: #( 'Core' 'Clap' ))
		gives: self fixtureLines allButLast , #( '	group: ''default'' with: #( ''Base'' ''UI'' ).' 'spec package: ''Model'' with: [ spec requires: #( ''Core'' ''Clap'' ) ]' )
]

{ #category : 'tests - add' }
BslPackageTransformationTest >> testAddPackageWithoutForBlockAddsItToTheMethod [

	document := BslBaselineDocument onMethods: { 'baseline: spec

	<baseline>
	spec package: ''Core''' }.
	document apply: (BslAddPackage name: 'UI').
	self assert: self baselineSource equals: 'baseline: spec

	<baseline>
	spec package: ''Core''.
	spec package: ''UI'''
]

{ #category : 'tests - requirements' }
BslPackageTransformationTest >> testAddRequirement [

	self assert: (BslAddRequirement package: 'UI' requirement: 'Model') gives: (self fixtureLines copy
			 at: 3 put: 'spec package: ''UI'' with: [ spec requires: #( ''Core'' ''Clap'' ''Model'' ) ].';
			 yourself)
]

{ #category : 'tests - requirements' }
BslPackageTransformationTest >> testAddRequirementForAnotherAttributeDeclaresThePackageThere [

	document apply: ((BslAddRequirement package: 'UI' requirement: 'Model') attribute: #gemstone).
	self assert: self baselineSource equals: (self sourceDeclaring: self fixtureLines) , '.
	spec for: #gemstone do: [
		spec package: ''UI'' with: [ spec requires: #( ''Model'' ) ] ]'
]

{ #category : 'tests - requirements' }
BslPackageTransformationTest >> testAddRequirementInACascade [

	document := self documentDeclaring: #( 'spec package: ''Core''.' 'spec package: ''UI'' with: [' '	spec' '		requires: #( ''Core'' );' '		postLoadDoIt: #register ]' ).
	self assert: (BslAddRequirement package: 'UI' requirement: 'Model') gives: #( 'spec package: ''Core''.' 'spec package: ''UI'' with: [' '	spec' '		requires: #( ''Core'' ''Model'' );' '		postLoadDoIt: #register ]' )
]

{ #category : 'tests - requirements' }
BslPackageTransformationTest >> testAddRequirementToABlockWithoutRequirement [

	document := self documentDeclaring: #( 'spec package: ''Core''.' 'spec package: ''UI'' with: [ spec postLoadDoIt: #register ]' ).
	self assert: (BslAddRequirement package: 'UI' requirement: 'Core') gives: #( 'spec package: ''Core''.' 'spec package: ''UI'' with: [ spec postLoadDoIt: #register. spec requires: #( ''Core'' ) ]' )
]

{ #category : 'tests - requirements' }
BslPackageTransformationTest >> testAddRequirementToAPackageRequiringAString [

	document := self documentDeclaring: #( 'spec package: ''Core''.' 'spec package: ''UI'' with: [ spec requires: ''Core'' ]' ).
	self assert: (BslAddRequirement package: 'UI' requirement: 'Model') gives: #( 'spec package: ''Core''.' 'spec package: ''UI'' with: [ spec requires: #( ''Core'' ''Model'' ) ]' )
]

{ #category : 'tests - requirements' }
BslPackageTransformationTest >> testAddRequirementToAPackageWithoutBlock [

	self assert: (BslAddRequirement package: 'Core' requirement: 'Clap') gives: (self fixtureLines copy
			 at: 2 put: 'spec package: ''Core'' with: [ spec requires: #( ''Clap'' ) ].';
			 yourself)
]

{ #category : 'tests - errors' }
BslPackageTransformationTest >> testAddingADeclaredNameIsRefused [

	self assertRefused: (BslAddPackage name: 'Base')
]

{ #category : 'tests - errors' }
BslPackageTransformationTest >> testAddingARequirementTwiceIsRefused [

	self assertRefused: (BslAddRequirement package: 'UI' requirement: 'Core')
]

{ #category : 'tests - errors' }
BslPackageTransformationTest >> testEditingAComputedRequirementIsRefused [

	document := self documentDeclaring: #( 'spec package: ''Core''.' 'spec package: ''UI'' with: [ spec requires: self coreNames ]' ).
	self assertRefused: (BslAddRequirement package: 'UI' requirement: 'Model')
]

{ #category : 'tests - remove and rename' }
BslPackageTransformationTest >> testRemovePackageDeclaredInSeveralBlocks [

	document := BslBaselineDocument onMethods: { 'baseline: spec

	<baseline>
	spec for: #common do: [
		spec package: ''Core''.
		spec package: ''UI'' ].
	spec for: #gemstone do: [ spec package: ''UI'' with: [ spec requires: #( ''Core'' ) ] ]' }.
	document apply: (BslRemovePackage name: 'UI').
	self assert: self baselineSource equals: 'baseline: spec

	<baseline>
	spec for: #common do: [
		spec package: ''Core'' ].
	spec for: #gemstone do: [ ]'
]

{ #category : 'tests - remove and rename' }
BslPackageTransformationTest >> testRemovePackageRemovesItsUses [

	self assert: (BslRemovePackage name: 'Core') gives: #( 'spec baseline: ''Clap'' with: [ spec repository: ''github://o/clap:v1.0.0/src'' ].' 'spec package: ''UI'' with: [ spec requires: #( ''Clap'' ) ].' 'spec' '	group: ''Base'' with: #(  );' '	group: ''default'' with: #( ''Base'' ''UI'' )' )
]

{ #category : 'tests - remove and rename' }
BslPackageTransformationTest >> testRemovePackageRequiredByACascade [

	document := self documentDeclaring: #( 'spec package: ''Model''.' 'spec' '	package: ''Core'' with: [ spec requires: #( ''Model'' ) ];' '	package: ''UI'' with: [ spec requires: #( ''Model'' ) ]' ).
	self assert: (BslRemovePackage name: 'Model') gives: #( 'spec' '	package: ''Core'';' '	package: ''UI''' )
]

{ #category : 'tests - requirements' }
BslPackageTransformationTest >> testRemoveRequirement [

	self assert: (BslRemoveRequirement package: 'UI' requirement: 'Clap') gives: (self fixtureLines copy
			 at: 3 put: 'spec package: ''UI'' with: [ spec requires: #( ''Core'' ) ].';
			 yourself)
]

{ #category : 'tests - remove and rename' }
BslPackageTransformationTest >> testRemoveTheFirstPackageOfACascade [

	document := self documentDeclaring: #( 'spec' '	package: ''Core'';' '	package: ''UI''' ).
	self assert: (BslRemovePackage name: 'Core') gives: #( 'spec' '	package: ''UI''' )
]

{ #category : 'tests - remove and rename' }
BslPackageTransformationTest >> testRemoveTheLastPackageOfACascade [

	document := self documentDeclaring: #( 'spec' '	package: ''Core'';' '	package: ''UI''' ).
	self assert: (BslRemovePackage name: 'UI') gives: #( 'spec' '	package: ''Core''' )
]

{ #category : 'tests - remove and rename' }
BslPackageTransformationTest >> testRemoveTheLastStatementOfABlock [

	document := self documentDeclaring: #( 'spec package: ''Core''.' 'spec package: ''UI''' ).
	self assert: (BslRemovePackage name: 'UI') gives: #( 'spec package: ''Core''' )
]

{ #category : 'tests - requirements' }
BslPackageTransformationTest >> testRemoveTheOnlyRequirement [

	document := self documentDeclaring: #( 'spec package: ''Core''.' 'spec package: ''UI'' with: [ spec requires: #( ''Core'' ) ]' ).
	self assert: (BslRemoveRequirement package: 'UI' requirement: 'Core') gives: #( 'spec package: ''Core''.' 'spec package: ''UI''' )
]

{ #category : 'tests - requirements' }
BslPackageTransformationTest >> testRemoveTheOnlyRequirementKeepsTheRestOfTheBlock [

	document := self documentDeclaring: #( 'spec package: ''Core''.' 'spec package: ''UI'' with: [ spec requires: ''Core''. spec postLoadDoIt: #register ]' ).
	self assert: (BslRemoveRequirement package: 'UI' requirement: 'Core') gives: #( 'spec package: ''Core''.' 'spec package: ''UI'' with: [ spec postLoadDoIt: #register ]' )
]

{ #category : 'tests - errors' }
BslPackageTransformationTest >> testRemovingAGroupAsAPackageIsRefused [

	self assertRefused: (BslRemovePackage name: 'Base')
]

{ #category : 'tests - errors' }
BslPackageTransformationTest >> testRemovingARequirementThePackageDoesNotHaveIsRefused [

	self assertRefused: (BslRemoveRequirement package: 'Core' requirement: 'UI')
]

{ #category : 'tests - errors' }
BslPackageTransformationTest >> testRemovingAnUndeclaredPackageIsRefused [

	self assertRefused: (BslRemovePackage name: 'Model')
]

{ #category : 'tests - remove and rename' }
BslPackageTransformationTest >> testRenamePackage [

	self assert: (BslRenamePackage from: 'Core' to: 'Kernel') gives: #( 'spec baseline: ''Clap'' with: [ spec repository: ''github://o/clap:v1.0.0/src'' ].' 'spec package: ''Kernel''.' 'spec package: ''UI'' with: [ spec requires: #( ''Kernel'' ''Clap'' ) ].' 'spec' '	group: ''Base'' with: #( ''Kernel'' );' '	group: ''default'' with: #( ''Base'' ''UI'' )' )
]

{ #category : 'tests - remove and rename' }
BslPackageTransformationTest >> testRenamePackageRequiredAsAString [

	document := self documentDeclaring: #( 'spec package: ''Core''.' 'spec package: ''UI'' with: [ spec requires: ''Core'' ]' ).
	self assert: (BslRenamePackage from: 'Core' to: 'Kernel') gives: #( 'spec package: ''Kernel''.' 'spec package: ''UI'' with: [ spec requires: ''Kernel'' ]' )
]

{ #category : 'tests - errors' }
BslPackageTransformationTest >> testRenamingToADeclaredNameIsRefused [

	self assertRefused: (BslRenamePackage from: 'Core' to: 'UI')
]

{ #category : 'tests - errors' }
BslPackageTransformationTest >> testRequiringItselfIsRefused [

	self assertRefused: (BslAddRequirement package: 'UI' requirement: 'UI')
]
