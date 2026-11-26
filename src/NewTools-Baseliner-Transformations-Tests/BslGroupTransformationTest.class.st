"
I test the transformations of groups and of their members, and the cases they refuse.
"
Class {
	#name : 'BslGroupTransformationTest',
	#superclass : 'BslTransformationTestCase',
	#category : 'NewTools-Baseliner-Transformations-Tests',
	#package : 'NewTools-Baseliner-Transformations-Tests'
}

{ #category : 'tests' }
BslGroupTransformationTest >> testAddGroup [

	self assert: (BslAddGroup name: 'Tests' members: #( 'UI' )) gives: self fixtureLines allButLast , #( '	group: ''default'' with: #( ''Base'' ''UI'' ).' 'spec group: ''Tests'' with: #( ''UI'' )' )
]

{ #category : 'tests' }
BslGroupTransformationTest >> testAddGroupMember [

	self assert: (BslAddGroupMember group: 'Base' member: 'UI') gives: (self fixtureLines copy
			 at: 5 put: '	group: ''Base'' with: #( ''Core'' ''UI'' );';
			 yourself)
]

{ #category : 'tests' }
BslGroupTransformationTest >> testAddGroupMemberToAGroupOfOneName [

	document := self documentDeclaring: #( 'spec package: ''Core''.' 'spec package: ''UI''.' 'spec group: ''Tests'' with: ''UI''' ).
	self assert: (BslAddGroupMember group: 'Tests' member: 'Core') gives: #( 'spec package: ''Core''.' 'spec package: ''UI''.' 'spec group: ''Tests'' with: #( ''UI'' ''Core'' )' )
]

{ #category : 'tests' }
BslGroupTransformationTest >> testAddGroupMemberToAnEmptyGroup [

	document := self documentDeclaring: #( 'spec package: ''UI''.' 'spec group: ''Tests'' with: #(  )' ).
	self assert: (BslAddGroupMember group: 'Tests' member: 'UI') gives: #( 'spec package: ''UI''.' 'spec group: ''Tests'' with: #( ''UI'' )' )
]

{ #category : 'tests - errors' }
BslGroupTransformationTest >> testAddingAGroupWithADeclaredNameIsRefused [

	self assertRefused: (BslAddGroup name: 'UI' members: #(  ))
]

{ #category : 'tests - errors' }
BslGroupTransformationTest >> testAddingAMemberToAnUndeclaredGroupIsRefused [

	self assertRefused: (BslAddGroupMember group: 'Tests' member: 'Core')
]

{ #category : 'tests - errors' }
BslGroupTransformationTest >> testAddingAMemberTwiceIsRefused [

	self assertRefused: (BslAddGroupMember group: 'Base' member: 'Core')
]

{ #category : 'tests' }
BslGroupTransformationTest >> testRemoveGroupMember [

	self assert: (BslRemoveGroupMember group: 'default' member: 'UI') gives: (self fixtureLines copy
			 at: 6 put: '	group: ''default'' with: #( ''Base'' )';
			 yourself)
]

{ #category : 'tests' }
BslGroupTransformationTest >> testRemoveGroupRemovesItsUses [

	self assert: (BslRemoveGroup name: 'Base') gives: (self fixtureLines first: 4) , #( '	group: ''default'' with: #( ''UI'' )' )
]

{ #category : 'tests' }
BslGroupTransformationTest >> testRemoveTheLastGroupOfACascade [

	self assert: (BslRemoveGroup name: 'default') gives: (self fixtureLines first: 4) , #( '	group: ''Base'' with: #( ''Core'' )' )
]

{ #category : 'tests' }
BslGroupTransformationTest >> testRemoveTheOnlyGroupMemberLeavesAnEmptyGroup [

	self assert: (BslRemoveGroupMember group: 'Base' member: 'Core') gives: (self fixtureLines copy
			 at: 5 put: '	group: ''Base'' with: #(  );';
			 yourself)
]

{ #category : 'tests - errors' }
BslGroupTransformationTest >> testRemovingANameThatIsNotAMemberIsRefused [

	self assertRefused: (BslRemoveGroupMember group: 'Base' member: 'UI')
]

{ #category : 'tests - errors' }
BslGroupTransformationTest >> testRemovingAPackageAsAGroupIsRefused [

	self assertRefused: (BslRemoveGroup name: 'Core')
]
