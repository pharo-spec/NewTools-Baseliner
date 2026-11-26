"
I rename a package in the baseline: its declarations and every list naming it. I do not rename the package in the image or in the repository. I refuse a new name that is already declared.

## Examples

```
BslRenamePackage instanceDemoCoreToKernel
```
"
Class {
	#name : 'BslRenamePackage',
	#superclass : 'BslTransformation',
	#instVars : [
		'oldName',
		'newName'
	],
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instance creation' }
BslRenamePackage class >> from: aString to: anotherString [

	^ self new
		  setOldName: aString newName: anotherString;
		  yourself
]

{ #category : 'instances' }
BslRenamePackage class >> instanceDemoCoreToKernel [

	<sampleInstance>
	^ self from: 'Demo-Core' to: 'Demo-Kernel'
]

{ #category : 'applying' }
BslRenamePackage >> checkPreconditionsIn: aSourceEditor [

	(aSourceEditor declarationsNamed: oldName kind: #package) ifEmpty: [
		self refuse: ('''{1}'' is not a declared package' format: { oldName }) ].
	newName isEmptyOrNil ifTrue: [ self refuse: 'A new name is needed' ].
	(aSourceEditor isDeclared: newName) ifTrue: [ self refuse: ('''{1}'' is already declared' format: { newName }) ]
]

{ #category : 'printing' }
BslRenamePackage >> description [

	^ 'Rename the package ''{1}'' to ''{2}''' format: {
		  oldName.
		  newName }
]

{ #category : 'applying' }
BslRenamePackage >> editWith: aSourceEditor [
	"Rename the package in its declarations and in every list naming it"

	(aSourceEditor declarationsNamed: oldName kind: #package) do: [ :each |
		aSourceEditor replace: (aSourceEditor nodeOf: each) arguments first in: each selector with: newName printString ].
	(aSourceEditor listsNaming: oldName) do: [ :each |
		aSourceEditor
			rename: oldName
			to: newName
			inList: each value
			in: each key ]
]

{ #category : 'accessing' }
BslRenamePackage >> newName [

	^ newName
]

{ #category : 'accessing' }
BslRenamePackage >> oldName [

	^ oldName
]

{ #category : 'accessing' }
BslRenamePackage >> setOldName: aString newName: anotherString [

	oldName := aString.
	newName := anotherString
]
