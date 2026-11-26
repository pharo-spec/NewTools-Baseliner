"
I test the transformations of project dependencies (adding, removing, setting the repository or what is loaded) and the removal of obsolete Metacello messages.
"
Class {
	#name : 'BslProjectTransformationTest',
	#superclass : 'BslTransformationTestCase',
	#category : 'NewTools-Baseliner-Transformations-Tests',
	#package : 'NewTools-Baseliner-Transformations-Tests'
}

{ #category : 'tests' }
BslProjectTransformationTest >> testAddProject [

	self
		assert: (BslAddProject name: 'Bloc' repository: 'github://pharo-graphics/Bloc:v2.0.0/src')
		gives: self fixtureLines allButLast , #( '	group: ''default'' with: #( ''Base'' ''UI'' ).' 'spec baseline: ''Bloc'' with: [ spec repository: ''github://pharo-graphics/Bloc:v2.0.0/src'' ]' )
]

{ #category : 'tests' }
BslProjectTransformationTest >> testAddProjectWithLoads [

	self
		assert: (BslAddProject name: 'Bloc' repository: 'github://pharo-graphics/Bloc:v2.0.0/src' loads: #( 'Bloc-Core' ))
		gives: self fixtureLines allButLast , #( '	group: ''default'' with: #( ''Base'' ''UI'' ).' 'spec baseline: ''Bloc'' with: [ spec repository: ''github://pharo-graphics/Bloc:v2.0.0/src''. spec loads: #( ''Bloc-Core'' ) ]' )
]

{ #category : 'tests - errors' }
BslProjectTransformationTest >> testAddingAProjectWithADeclaredNameIsRefused [

	self assertRefused: (BslAddProject name: 'Core' repository: 'github://o/core:v1.0.0/src')
]

{ #category : 'tests' }
BslProjectTransformationTest >> testRemoveObsoleteApi [

	document := self documentDeclaring: #( 'spec author: ''me''.' 'spec blessing: #baseline.' 'spec package: ''Core''' ).
	self assert: BslRemoveObsoleteApi new gives: #( 'spec package: ''Core''' )
]

{ #category : 'tests' }
BslProjectTransformationTest >> testRemoveOneObsoleteMessage [

	document := self documentDeclaring: #( 'spec author: ''me''.' 'spec blessing: #baseline.' 'spec package: ''Core''' ).
	self assert: (BslRemoveObsoleteApi selector: #author:) gives: #( 'spec blessing: #baseline.' 'spec package: ''Core''' )
]

{ #category : 'tests' }
BslProjectTransformationTest >> testRemoveProjectRemovesItsUses [

	self assert: (BslRemoveProject name: 'Clap') gives: { self fixtureLines second. 'spec package: ''UI'' with: [ spec requires: #( ''Core'' ) ].' } , self fixtureLines allButFirst allButFirst allButFirst
]

{ #category : 'tests - errors' }
BslProjectTransformationTest >> testRemovingAPackageAsAProjectIsRefused [

	self assertRefused: (BslRemoveProject name: 'Core')
]

{ #category : 'tests - errors' }
BslProjectTransformationTest >> testRemovingObsoleteApiFromABaselineWithoutIsRefused [

	self assertRefused: BslRemoveObsoleteApi new
]

{ #category : 'tests' }
BslProjectTransformationTest >> testSetNoLoadsRemovesThem [

	document := self documentDeclaring: #( 'spec baseline: ''Clap'' with: [ spec repository: ''github://o/clap:v1.0.0/src''; loads: #( ''Clap-Core'' ) ]' ).
	self assert: (BslSetProjectLoads project: 'Clap' loads: #(  )) gives: #( 'spec baseline: ''Clap'' with: [ spec repository: ''github://o/clap:v1.0.0/src'' ]' )
]

{ #category : 'tests' }
BslProjectTransformationTest >> testSetProjectLoads [

	self assert: (BslSetProjectLoads project: 'Clap' loads: #( 'Clap-Core' )) gives: (self fixtureLines copy
			 at: 1 put: 'spec baseline: ''Clap'' with: [ spec repository: ''github://o/clap:v1.0.0/src''. spec loads: #( ''Clap-Core'' ) ].';
			 yourself)
]

{ #category : 'tests' }
BslProjectTransformationTest >> testSetProjectLoadsReplacesThem [

	document := self documentDeclaring: #( 'spec baseline: ''Clap'' with: [ spec repository: ''github://o/clap:v1.0.0/src''; loads: #( ''Clap-Core'' ) ]' ).
	self assert: (BslSetProjectLoads project: 'Clap' loads: #( 'Clap-Core' 'Clap-Tests' )) gives: #( 'spec baseline: ''Clap'' with: [ spec repository: ''github://o/clap:v1.0.0/src''; loads: #( ''Clap-Core'' ''Clap-Tests'' ) ]' )
]

{ #category : 'tests' }
BslProjectTransformationTest >> testSetProjectRepository [

	self assert: (BslSetProjectRepository project: 'Clap' repository: 'github://o/clap:v1.1.0/src') gives: (self fixtureLines copy
			 at: 1 put: 'spec baseline: ''Clap'' with: [ spec repository: ''github://o/clap:v1.1.0/src'' ].';
			 yourself)
]

{ #category : 'tests - errors' }
BslProjectTransformationTest >> testSettingTheRepositoryOfAnUndeclaredProjectIsRefused [

	self assertRefused: (BslSetProjectRepository project: 'Bloc' repository: 'github://pharo-graphics/Bloc:v2.0.0/src')
]
