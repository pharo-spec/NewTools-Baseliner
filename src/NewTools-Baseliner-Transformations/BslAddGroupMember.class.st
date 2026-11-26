"
I add a member to a group.

## Examples

```
BslAddGroupMember instanceDefaultWithCore
```
"
Class {
	#name : 'BslAddGroupMember',
	#superclass : 'BslAddMember',
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instance creation' }
BslAddGroupMember class >> group: aGroupName member: aName [

	^ self new
		  setOwner: aGroupName member: aName;
		  yourself
]

{ #category : 'instances' }
BslAddGroupMember class >> instanceDefaultWithCore [

	<sampleInstance>
	^ self group: 'default' member: 'Demo-Core'
]

{ #category : 'applying' }
BslAddGroupMember >> addMemberTo: aDeclarationNode in: aSelector with: aSourceEditor [

	aSourceEditor add: member toList: aDeclarationNode arguments last in: aSelector
]

{ #category : 'printing' }
BslAddGroupMember >> description [

	^ 'Add ''{1}'' to the group ''{2}''{3}' format: {
		  member.
		  owner.
		  (self forText: self attribute) }
]

{ #category : 'private' }
BslAddGroupMember >> listsOf: aDeclaration in: aSourceEditor [

	^ { (aSourceEditor nodeOf: aDeclaration) arguments last }
]

{ #category : 'applying' }
BslAddGroupMember >> newDeclarationIn: aSourceEditor [

	^ '{1} group: {2} with: {3}' format: {
		  aSourceEditor specName.
		  owner printString.
		  (aSourceEditor literalArrayOf: { member }) }
]

{ #category : 'private' }
BslAddGroupMember >> ownerKind [

	^ #group
]
