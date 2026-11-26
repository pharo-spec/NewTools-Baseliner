"
I remove a member from a group, leaving an empty group (`#(  )`) when it was the last one.

## Examples

```
BslRemoveGroupMember instanceDefaultWithoutUi
```
"
Class {
	#name : 'BslRemoveGroupMember',
	#superclass : 'BslRemoveMember',
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instance creation' }
BslRemoveGroupMember class >> group: aGroupName member: aName [

	^ self new
		  setOwner: aGroupName member: aName;
		  yourself
]

{ #category : 'instances' }
BslRemoveGroupMember class >> instanceDefaultWithoutUi [

	<sampleInstance>
	^ self group: 'default' member: 'Demo-UI'
]

{ #category : 'printing' }
BslRemoveGroupMember >> description [

	^ 'Remove ''{1}'' from the group ''{2}''' format: {
		  member.
		  owner }
]

{ #category : 'private' }
BslRemoveGroupMember >> listsOf: aDeclaration in: aSourceEditor [

	^ { (aSourceEditor nodeOf: aDeclaration) arguments last }
]

{ #category : 'private' }
BslRemoveGroupMember >> ownerKind [

	^ #group
]
