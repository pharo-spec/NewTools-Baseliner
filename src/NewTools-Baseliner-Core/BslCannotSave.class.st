"
I am signaled when a change of a `BslBaselineDocument` cannot be written to its origin; my message text says why, for the user: a method changed in the class since the document read it.

The `save:of:` methods of the `BslOrigin`s signal me before writing anything, so `BslBaselineDocument>>apply:` and `undo` change nothing; `StBaselinerPresenter>>applyTransformation:` and `undo` show my text.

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
