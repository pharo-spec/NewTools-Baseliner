"
I make a package stop requiring a name.

## Examples

```
BslRemoveRequirement instanceUiWithoutBloc
```
"
Class {
	#name : 'BslRemoveRequirement',
	#superclass : 'BslRemoveMember',
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslRemoveRequirement class >> instanceUiWithoutBloc [

	<sampleInstance>
	^ self package: 'Demo-UI' requirement: 'Bloc'
]

{ #category : 'instance creation' }
BslRemoveRequirement class >> package: aPackageName requirement: aName [

	^ self new
		  setOwner: aPackageName member: aName;
		  yourself
]

{ #category : 'printing' }
BslRemoveRequirement >> description [

	^ 'Remove the requirement of ''{1}'' on ''{2}''' format: {
		  owner.
		  member }
]

{ #category : 'private' }
BslRemoveRequirement >> listsOf: aDeclaration in: aSourceEditor [

	^ aSourceEditor requirementListsOf: (aSourceEditor nodeOf: aDeclaration)
]

{ #category : 'private' }
BslRemoveRequirement >> ownerKind [

	^ #package
]
