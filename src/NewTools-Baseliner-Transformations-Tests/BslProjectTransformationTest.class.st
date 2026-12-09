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

{ #category : 'tests - project declarations' }
BslProjectTransformationTest >> testCleaningAlsoRemovesTheSourceFolder [

	| changes |
	document := self documentDeclaring: #( 'spec baseline: ''W'' with: [ spec repository: ''github://o/w:v1.0.0/src'' ].' ).
	changes := (BslDeclareWithProject project: 'W' removingPath: true) changesIn: document.
	self assert:
		(changes first newSource includesSubstring: 'spec project: ''W'' with: [ spec repository: ''github://o/w:v1.0.0'' ].')
]

{ #category : 'tests - project declarations' }
BslProjectTransformationTest >> testDeclareWithProject [
	"No className: is added: Metacello resolves BaselineOfW for project: 'W' as for baseline: 'W'"

	| changes |
	document := self documentDeclaring:
		            #( 'spec baseline: ''W'' with: [ spec repository: ''github://o/w:v1.0.0/src''; loads: #( ''Core'' ) ].' ).
	changes := (BslDeclareWithProject project: 'W') changesIn: document.
	self assert: (changes first newSource includesSubstring: 'spec project: ''W'' with: [
			spec
				repository: ''github://o/w:v1.0.0/src'';
				loads: #( ''Core'' ) ].').
	self deny: (changes first newSource includesSubstring: 'className:')
]

{ #category : 'tests - project declarations' }
BslProjectTransformationTest >> testDeclareWithProjectKeepsItsClassName [

	| changes |
	document := self documentDeclaring:
		            #( 'spec baseline: ''W'' with: [ spec className: ''BaselineOfWorld''; repository: ''github://o/w:v1.0.0'' ].' ).
	changes := (BslDeclareWithProject project: 'W') changesIn: document.
	self deny: (changes first newSource includesSubstring: 'BaselineOfW''').
	self assert: (changes first newSource includesSubstring: 'className: ''BaselineOfWorld''')
]

{ #category : 'tests - project declarations' }
BslProjectTransformationTest >> testDeclaringWithProjectAProjectNotDeclaredWithBaselineIsRefused [

	document := self documentDeclaring:
		            #( 'spec project: ''W'' with: [ spec className: ''BaselineOfW''; repository: ''github://o/w:v1.0.0'' ].' ).
	self assertRefused: (BslDeclareWithProject project: 'W')
]

{ #category : 'tests - copies' }
BslProjectTransformationTest >> testExpandACopyKeepsWhatItSets [

	| changes |
	document := self documentDeclaring:
		            #( 'spec project: ''W'' with: [ spec className: ''BaselineOfW''; loads: #( ''Core'' ); repository: ''github://o/w:v1.0.0/src'' ].'
		               'spec project: ''W Tests'' copyFrom: ''W'' with: [ spec loads: #( ''Tests'' ) ].' ).
	changes := (BslExpandProjectCopy project: 'W Tests') changesIn: document.
	self assert: (changes first newSource includesSubstring: 'spec project: ''W Tests'' with: [
			spec
				loads: #( ''Tests'' );
				className: ''BaselineOfW'';
				repository: ''github://o/w:v1.0.0/src'' ].')
]

{ #category : 'tests - copies' }
BslProjectTransformationTest >> testExpandACopyOfABaseline [

	| changes |
	document := self documentDeclaring: #( 'spec baseline: ''W'' with: [ spec repository: ''github://o/w:v1.0.0/src'' ].'
		               'spec project: ''W Tests'' copyFrom: ''W'' with: [ spec loads: #( ''Tests'' ) ].' ).
	changes := (BslExpandProjectCopy project: 'W Tests') changesIn: document.
	self assert: (changes first newSource includesSubstring: 'spec project: ''W Tests'' with: [
			spec
				loads: #( ''Tests'' );
				className: ''BaselineOfW'';
				repository: ''github://o/w:v1.0.0/src'' ].')
]

{ #category : 'tests - copies' }
BslProjectTransformationTest >> testExpandingACopyOfACopyIsRefused [

	document := self documentDeclaring: #( 'spec baseline: ''W'' with: [ spec repository: ''github://o/w:v1.0.0/src'' ].'
		               'spec project: ''W Tools'' copyFrom: ''W'' with: [ spec loads: #( ''Tools'' ) ].'
		               'spec project: ''W Tools Tests'' copyFrom: ''W Tools'' with: [ spec loads: #( ''Tests'' ) ].' ).
	self assertRefused: (BslExpandProjectCopy project: 'W Tools Tests')
]

{ #category : 'tests - copies' }
BslProjectTransformationTest >> testExpandingAProjectThatIsNotACopyIsRefused [

	document := self documentDeclaring: #( 'spec baseline: ''W'' with: [ spec repository: ''github://o/w:v1.0.0/src'' ].' ).
	self assertRefused: (BslExpandProjectCopy project: 'W')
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

{ #category : 'tests' }
BslProjectTransformationTest >> testRemoveRepositoryPaths [

	document := self documentDeclaring: #( 'spec baseline: ''A'' with: [ spec repository: ''github://o/a:v1.0.0/src'' ].'
		               'spec baseline: ''B'' with: [ spec repository: ''gitlab://gitlab.inria.fr:RMOD/b/src/main'' ].'
		               'spec baseline: ''C'' with: [ spec repository: ''github://o/c'' ].'
		               'spec baseline: ''D'' with: [ spec repository: ''filetree:///tmp/d/src'' ].' ).
	self assert: BslRemoveRepositoryPaths new gives: #( 'spec baseline: ''A'' with: [ spec repository: ''github://o/a:v1.0.0'' ].'
		   'spec baseline: ''B'' with: [ spec repository: ''gitlab://gitlab.inria.fr:RMOD/b'' ].'
		   'spec baseline: ''C'' with: [ spec repository: ''github://o/c'' ].'
		   'spec baseline: ''D'' with: [ spec repository: ''filetree:///tmp/d/src'' ].' )
]

{ #category : 'tests - doits' }
BslProjectTransformationTest >> testRemoveTheBaselineDoItKeepsTheSameDoItOfAPackage [

	document := self documentDeclaring:
		            #( 'spec postLoadDoIt: #registerTools.' 'spec package: ''UI'' with: [ spec postLoadDoIt: #registerTools ].' ).
	self
		assert: (BslRemoveLoadDoIt post: #registerTools of: document baselineClassName)
		gives: #( 'spec package: ''UI'' with: [ spec postLoadDoIt: #registerTools ].' )
]

{ #category : 'tests - doits' }
BslProjectTransformationTest >> testRemoveTheDoItOfOnePackageKeepsTheSameDoItOfAnother [

	document := self documentDeclaring:
		            #( 'spec package: ''Core'' with: [ spec requires: #( ''UI'' ); postLoadDoIt: #registerTools ].'
		               'spec package: ''UI'' with: [ spec postLoadDoIt: #registerTools ].' ).
	self
		assert: (BslRemoveLoadDoIt post: #registerTools of: 'Core')
		gives:
		#( 'spec package: ''Core'' with: [ spec requires: #( ''UI'' ) ].' 'spec package: ''UI'' with: [ spec postLoadDoIt: #registerTools ].' )
]

{ #category : 'tests - doits' }
BslProjectTransformationTest >> testRemoveTheOnlyDoItOfTheBaselineKeepsItsForBlock [

	| original |
	document := self documentDeclaring: #( 'spec postLoadDoIt: #registerTools.' ).
	original := document sourceOf: #baseline:.
	document apply: (BslRemoveLoadDoIt post: #registerTools of: document baselineClassName).
	self assert: ((document sourceOf: #baseline:) includesSubstring: 'spec for: #common do: [').
	self deny: ((document sourceOf: #baseline:) includesSubstring: 'registerTools').
	document undo.
	self assert: (document sourceOf: #baseline:) equals: original
]

{ #category : 'tests - doits' }
BslProjectTransformationTest >> testRemoveTheOnlyMessageOfABlockRemovesTheBlock [

	document := self documentDeclaring: #( 'spec package: ''UI'' with: [ spec postLoadDoIt: #registerTools ].' ).
	self assert: (BslRemoveLoadDoIt post: #registerTools of: 'UI') gives: #( 'spec package: ''UI''.' )
]

{ #category : 'tests - doits' }
BslProjectTransformationTest >> testRemoveThePostLoadDoItOfAPackage [

	document := self documentDeclaring:
		            #( 'spec package: ''Core''.' 'spec package: ''UI'' with: [ spec requires: #( ''Core'' ); postLoadDoIt: #registerTools ].' ).
	self
		assert: (BslRemoveLoadDoIt post: #registerTools of: 'UI')
		gives: #( 'spec package: ''Core''.' 'spec package: ''UI'' with: [ spec requires: #( ''Core'' ) ].' )
]

{ #category : 'tests - doits' }
BslProjectTransformationTest >> testRemoveThePreLoadDoItOfTheBaseline [

	document := self documentDeclaring: #( 'spec preLoadDoIt: #prepare.' 'spec package: ''Core''.' ).
	self assert: (BslRemoveLoadDoIt pre: #prepare of: document baselineClassName) gives: #( 'spec package: ''Core''.' )
]

{ #category : 'tests - errors' }
BslProjectTransformationTest >> testRemovingALoadDoItNotSentIsRefused [

	self assertRefused: (BslRemoveLoadDoIt post: #registerTools of: 'UI')
]

{ #category : 'tests - errors' }
BslProjectTransformationTest >> testRemovingAPackageAsAProjectIsRefused [

	self assertRefused: (BslRemoveProject name: 'Core')
]

{ #category : 'tests - errors' }
BslProjectTransformationTest >> testRemovingObsoleteApiFromABaselineWithoutIsRefused [

	self assertRefused: BslRemoveObsoleteApi new
]

{ #category : 'tests - errors' }
BslProjectTransformationTest >> testRemovingRepositoryPathsWithoutAnyIsRefused [

	document := self documentDeclaring: #( 'spec baseline: ''C'' with: [ spec repository: ''github://o/c:v1.0.0'' ].' ).
	self assertRefused: BslRemoveRepositoryPaths new
]

{ #category : 'tests - repository paths' }
BslProjectTransformationTest >> testRemovingTheFolderOfACopyChangesTheProjectItCopies [

	document := self documentDeclaring:
		            #( 'spec baseline: ''Bloc'' with: [ spec repository: ''github://pharo-graphics/Bloc:v2.0.0/src'' ].'
		               'spec project: ''Bloc Tests'' copyFrom: ''Bloc'' with: [ spec loads: #( ''Tests'' ) ].' ).
	document apply: (BslRemoveRepositoryPath project: 'Bloc Tests' repository: 'github://pharo-graphics/Bloc:v2.0.0/src').
	self assert: ((document sourceOf: #baseline:) includesSubstring: 'spec repository: ''github://pharo-graphics/Bloc:v2.0.0'' ]')
]

{ #category : 'tests - repository paths' }
BslProjectTransformationTest >> testRemovingTheFolderOfARepository [

	document := self documentDeclaring:
		            #( 'spec baseline: ''Bloc'' with: [ spec repository: ''github://pharo-graphics/Bloc:v2.0.0/src'' ].' ).
	document apply: (BslRemoveRepositoryPath project: 'Bloc' repository: 'github://pharo-graphics/Bloc:v2.0.0/src').
	self assert: ((document sourceOf: #baseline:) includesSubstring: 'spec repository: ''github://pharo-graphics/Bloc:v2.0.0'' ]')
]

{ #category : 'tests - errors' }
BslProjectTransformationTest >> testRemovingTheFolderOfARepositoryWithoutFolderIsRefused [

	document := self documentDeclaring:
		            #( 'spec baseline: ''Bloc'' with: [ spec repository: ''github://pharo-graphics/Bloc:v2.0.0'' ].' ).
	self
		should: [ document apply: (BslRemoveRepositoryPath project: 'Bloc' repository: 'github://pharo-graphics/Bloc:v2.0.0') ]
		raise: BslTransformationRefused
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

{ #category : 'tests - copies' }
BslProjectTransformationTest >> testSetTheLoadsOfACopyChangesTheCopy [

	document := self documentDeclaring: #( 'spec baseline: ''W'' with: [ spec repository: ''github://o/w:v1.0.0/src'' ].'
		               'spec project: ''W Tools'' copyFrom: ''W'' with: [ spec loads: #( ''Tools'' ) ].' ).
	self
		assert: (BslSetProjectLoads project: 'W Tools' loads: #( 'Core' ))
		gives: #( 'spec baseline: ''W'' with: [ spec repository: ''github://o/w:v1.0.0/src'' ].'
			   'spec project: ''W Tools'' copyFrom: ''W'' with: [ spec loads: #( ''Core'' ) ].' )
]

{ #category : 'tests - copies' }
BslProjectTransformationTest >> testSetTheRepositoryOfACopyChangesTheRepositoryOfItsSource [

	document := self documentDeclaring: #( 'spec baseline: ''W'' with: [ spec repository: ''github://o/w:v1.0.0/src'' ].'
		               'spec project: ''W Tools'' copyFrom: ''W'' with: [ spec loads: #( ''Tools'' ) ].' ).
	self
		assert: (BslSetProjectRepository project: 'W Tools' repository: 'github://o/w:v1.1.0/src')
		gives: #( 'spec baseline: ''W'' with: [ spec repository: ''github://o/w:v1.1.0/src'' ].'
			   'spec project: ''W Tools'' copyFrom: ''W'' with: [ spec loads: #( ''Tools'' ) ].' )
]

{ #category : 'tests - copies' }
BslProjectTransformationTest >> testSetTheRepositoryOfACopyOfACopyChangesTheRepositoryOfTheFirstSource [

	document := self documentDeclaring: #( 'spec baseline: ''W'' with: [ spec repository: ''github://o/w:v1.0.0/src'' ].'
		               'spec project: ''W Tools'' copyFrom: ''W'' with: [ spec loads: #( ''Tools'' ) ].'
		               'spec project: ''W Tools Tests'' copyFrom: ''W Tools'' with: [ spec loads: #( ''Tests'' ) ].' ).
	self
		assert: (BslSetProjectRepository project: 'W Tools Tests' repository: 'github://o/w:v1.1.0/src')
		gives: #( 'spec baseline: ''W'' with: [ spec repository: ''github://o/w:v1.1.0/src'' ].'
			   'spec project: ''W Tools'' copyFrom: ''W'' with: [ spec loads: #( ''Tools'' ) ].'
			   'spec project: ''W Tools Tests'' copyFrom: ''W Tools'' with: [ spec loads: #( ''Tests'' ) ].' )
]

{ #category : 'tests - errors' }
BslProjectTransformationTest >> testSettingTheRepositoryOfAnUndeclaredProjectIsRefused [

	self assertRefused: (BslSetProjectRepository project: 'Bloc' repository: 'github://pharo-graphics/Bloc:v2.0.0/src')
]

{ #category : 'tests - doits' }
BslProjectTransformationTest >> testTheDescriptionOfARemovalOfALoadDoIt [

	self
		assert: (BslRemoveLoadDoIt post: #registerTools of: 'UI') description
		equals: 'Remove the post load doit #registerTools of ''UI'''
]

{ #category : 'tests - repository paths' }
BslProjectTransformationTest >> testTheDescriptionOfRemovingTheFolderOfARepository [

	self
		assert: (BslRemoveRepositoryPath project: 'Bloc' repository: 'github://pharo-graphics/Bloc:v2.0.0/src') description
		equals: 'Remove the source folder ''src'' from the repository of ''Bloc'''
]
