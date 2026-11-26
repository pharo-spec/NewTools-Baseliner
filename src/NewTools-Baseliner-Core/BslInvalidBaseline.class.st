"
I am signaled when a source cannot be read as a baseline: it is not Tonel, it defines no class, its class is not a `BaselineOf`, or no method of it has the `<baseline>` pragma.

`BslBaselineDocument` signals me while it is created, so that a document always has a class definition and a baseline method.

## Examples

```
BslInvalidBaseline instanceNoPragma
```
"
Class {
	#name : 'BslInvalidBaseline',
	#superclass : 'Error',
	#category : 'NewTools-Baseliner-Core',
	#package : 'NewTools-Baseliner-Core'
}

{ #category : 'instances' }
BslInvalidBaseline class >> instanceNoPragma [

	<sampleInstance>
	^ self new
		  messageText: 'BaselineOfFoo has no method with the <baseline> pragma';
		  yourself
]
