"
I am signaled when a `BslBaselineDocument` cannot be saved; my message text says why, for the user: the document was given as text and has nowhere to go, or a method changed in the class or the file since the document read it.

`BslBaselineDocument>>save` and the `save:of:` methods of the `BslOrigin`s signal me before writing anything; `StBaselinerPresenter>>saveDocument` shows my text.

## Examples

```
BslCannotSave instanceChangedSinceRead
```
"
Class {
	#name : 'BslCannotSave',
	#superclass : 'Error',
	#category : 'NewTools-Baseliner-Core',
	#package : 'NewTools-Baseliner-Core'
}

{ #category : 'instances' }
BslCannotSave class >> instanceChangedSinceRead [

	<sampleInstance>
	^ self new
		  messageText: 'BaselineOfDemo>>baseline: changed since it was read: open the baseline again';
		  yourself
]
