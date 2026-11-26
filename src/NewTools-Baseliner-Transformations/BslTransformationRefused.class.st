"
I am signaled when a transformation does not apply to a baseline; my message text says why, for the user.

`BslTransformation>>refuse:` and `BslSourceEditor` (a computed list, a message that is not a statement, a change that would not compile) signal me; `StBaselinerPresenter>>previewAndApply:` shows my text instead of the preview.

## Examples

```
BslTransformationRefused instanceAlreadyDeclared
```
"
Class {
	#name : 'BslTransformationRefused',
	#superclass : 'Error',
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslTransformationRefused class >> instanceAlreadyDeclared [

	<sampleInstance>
	^ self new
		  messageText: '''Demo-Core'' is already declared';
		  yourself
]
